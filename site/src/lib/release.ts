// 构建时读取最新的 GitHub Release，保证页面、llms.txt、JSON-LD 里的版本号永远是当前版本。
// CI 里 scripts/fetch-dmg.sh 会把同一个 DMG 下载到 public/dl/，官网自己提供下载（国内访问 GitHub 较慢）。
import { existsSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
import { site } from "../data/site";

export interface Release {
	version: string;
	date: string; // YYYY-MM-DD
	notes: string;
	dmgName: string;
	size: number; // bytes
	sha256: string | null;
	githubUrl: string;
	localUrl: string | null; // 官网自托管的下载地址
	isFallback: boolean;
}

let cached: Release | null = null;

function fallback(): Release {
	// 还没有 Release 时，从 CHANGELOG.md 取最新版本号
	const log = readFileSync(join(process.cwd(), "..", "CHANGELOG.md"), "utf8");
	const m = log.match(/^## (\d+\.\d+\.\d+) · (\d{4}-\d{2}-\d{2})/m);
	const version = m?.[1] ?? "0.1.0";
	return {
		version,
		date: m?.[2] ?? "2026-12-04",
		notes: "",
		dmgName: `DramaPad-${version}.dmg`,
		size: 0,
		sha256: null,
		githubUrl: `${site.repoUrl}/releases/latest`,
		localUrl: null,
		isFallback: true,
	};
}

export async function latestRelease(): Promise<Release> {
	if (cached) return cached;
	try {
		const headers: Record<string, string> = { Accept: "application/vnd.github+json", "User-Agent": "dramapad-site-build" };
		if (process.env.GITHUB_TOKEN) headers.Authorization = `Bearer ${process.env.GITHUB_TOKEN}`;
		const res = await fetch(`https://api.github.com/repos/${site.repo}/releases/latest`, { headers });
		if (!res.ok) throw new Error(`GitHub API ${res.status}`);
		const r = await res.json();
		const dmg = r.assets.find((a: { name: string }) => /^DramaPad-.*\.dmg$/.test(a.name));
		if (!dmg) throw new Error("release has no DMG");
		const shaAsset = r.assets.find((a: { name: string }) => a.name === `${dmg.name}.sha256`);
		let sha256: string | null = null;
		if (shaAsset) {
			const t = await (await fetch(shaAsset.browser_download_url, { headers: { "User-Agent": "dramapad-site-build" } })).text();
			sha256 = t.trim().split(/\s+/)[0] || null;
		}
		const localFile = join(process.cwd(), "public", "dl", dmg.name);
		cached = {
			version: String(r.tag_name).replace(/^v/, ""),
			date: String(r.published_at).slice(0, 10),
			notes: r.body ?? "",
			dmgName: dmg.name,
			size: dmg.size,
			sha256,
			githubUrl: dmg.browser_download_url,
			localUrl: existsSync(localFile) && statSync(localFile).size === dmg.size ? `/dl/${dmg.name}` : null,
			isFallback: false,
		};
	} catch (e) {
		console.warn(`[release] ${(e as Error).message}; using CHANGELOG fallback`);
		cached = fallback();
	}
	return cached;
}

export const downloadUrl = (r: Release) => r.localUrl ?? r.githubUrl;
export const sizeLabel = (r: Release) => (r.size ? `${(r.size / 1024 / 1024).toFixed(1)} MB` : "");
