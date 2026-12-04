// 构建后自检：任何一条不过都让构建失败，避免把坏页面部署出去。
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs";
import { dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const dist = join(root, "dist");
const errors = [];
const walk = (d) => readdirSync(d).flatMap((n) => (statSync(join(d, n)).isDirectory() ? walk(join(d, n)) : [join(d, n)]));
const files = walk(dist);
const html = new Map(files.filter((f) => f.endsWith(".html")).map((f) => [f, readFileSync(f, "utf8")]));
const rel = (f) => relative(dist, f);
const host = "dramapad.hidawnllc.com";

const resolve = (p) => {
	if (p === "/") return join(dist, "index.html");
	const direct = join(dist, p);
	if (existsSync(direct) && statSync(direct).isFile()) return direct;
	return existsSync(join(dist, `${p}.html`)) ? join(dist, `${p}.html`) : null;
};

for (const [file, text] of html) {
	const where = rel(file);
	// 除 JSON-LD 外不允许任何脚本；不允许内联样式（CSP 禁止）
	const scripts = [...text.matchAll(/<script\b([^>]*)>/gi)].filter((m) => !/type="application\/ld\+json"/.test(m[1]));
	if (scripts.length) errors.push(`${where}: contains executable <script>`);
	if (/<style\b/i.test(text) || /<[^>]*\sstyle\s*=/i.test(text)) errors.push(`${where}: inline style`);
	if (/<[^>]*\son[a-z]+\s*=/i.test(text)) errors.push(`${where}: on*= handler`);
	// 不加载任何外部资源（国内访问稳定 + CSP）
	for (const m of text.matchAll(/<(link|img|source|video|track|iframe)\b[^>]*\s(?:href|src|poster)="(https?:[^"]*)"/gi)) {
		const isLinkMeta = m[1] === "link" && /rel="(canonical|alternate|sitemap)"/.test(m[0]);
		if (!isLinkMeta && new URL(m[2]).hostname !== host) errors.push(`${where}: external resource ${m[2]}`);
	}
	// 占位符
	if (/\[(VERSION|SIZE|DATE|CHECKSUM)\]|\b(TODO|TBD|lorem ipsum)\b/i.test(text.replace(/<[^>]+>/g, " "))) errors.push(`${where}: placeholder text`);
	// 404 以外的页面：必须有 canonical、description、免责声明、JSON-LD
	if (!where.startsWith("404")) {
		if (!/rel="canonical"/.test(text)) errors.push(`${where}: no canonical`);
		if (!/name="description"/.test(text)) errors.push(`${where}: no description`);
		if (!/与红果短剧、字节跳动、Apple 均无关联|not affiliated with Hongguo/.test(text)) errors.push(`${where}: no disclaimer`);
		const ld = text.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/);
		if (!ld) errors.push(`${where}: no JSON-LD`);
		else try { JSON.parse(ld[1]); } catch { errors.push(`${where}: invalid JSON-LD`); }
		if ((text.match(/<h1\b/g) ?? []).length !== 1) errors.push(`${where}: must have exactly one <h1>`);
	}
	// 站内链接与锚点
	for (const m of text.matchAll(/\shref="([^"]+)"/g)) {
		const href = m[1];
		if (/^(https?:|mailto:)/.test(href)) continue;
		const [p, hash] = href.split("#");
		const target = p === "" ? file : resolve(p);
		if (!target) { errors.push(`${where}: broken link ${href}`); continue; }
		if (hash && target.endsWith(".html") && !new RegExp(`\\sid="${hash}"`).test(html.get(target) ?? "")) errors.push(`${where}: missing #${hash}`);
	}
}

// sitemap 必须覆盖所有可收录页面
const sitemap = readFileSync(join(dist, "sitemap.xml"), "utf8");
for (const f of html.keys()) {
	const r = rel(f);
	if (r.startsWith("404")) continue;
	const path = r === "index.html" ? "/" : `/${r.replace(/\.html$/, "")}`;
	if (!sitemap.includes(`<loc>https://${host}${path === "/" ? "/" : path}</loc>`)) errors.push(`sitemap missing ${path}`);
}
for (const must of ["llms.txt", "llms-full.txt", "robots.txt", "_headers", "og.jpg", "demo/demo.mp4", "demo/poster.jpg"]) {
	if (!existsSync(join(dist, must))) errors.push(`missing ${must}`);
}

if (errors.length) {
	console.error(`check-site: ${errors.length} problem(s)\n- ${errors.join("\n- ")}`);
	process.exit(1);
}
console.log(`check-site: ${html.size} pages OK`);
