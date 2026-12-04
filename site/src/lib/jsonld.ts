// JSON-LD 生成。所有数据来自 site.ts / faq.ts / release.ts，避免与页面内容不一致。
import { site } from "../data/site";
import type { QA } from "../data/faq";
import { type Release, downloadUrl } from "./release";

const abs = (p: string) => new URL(p, site.url).toString();

export const organization = () => ({
	"@type": "Organization",
	"@id": `${site.companyUrl}/#org`,
	name: site.company,
	url: site.companyUrl,
	email: site.email,
});

export const software = (r: Release, lang: "zh-CN" | "en") => ({
	"@type": "SoftwareApplication",
	"@id": `${site.url}/#app`,
	name: site.name,
	alternateName: [site.nameZh, site.nameEn],
	description: lang === "en" ? site.summaryEn : site.summaryZh,
	applicationCategory: "UtilitiesApplication",
	operatingSystem: "macOS 15 or later",
	softwareVersion: r.version,
	datePublished: r.date,
	downloadUrl: abs(downloadUrl(r)),
	installUrl: abs(lang === "en" ? "/en/download" : "/download"),
	fileSize: r.size ? `${Math.round(r.size / 1024)}KB` : undefined,
	license: "https://opensource.org/licenses/MIT",
	isAccessibleForFree: true,
	offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
	sameAs: [site.repoUrl],
	image: abs("/icon-512.png"),
	screenshot: abs("/demo/poster.jpg"),
	publisher: { "@id": `${site.companyUrl}/#org` },
	inLanguage: lang,
});

export const video = (lang: "zh-CN" | "en") => ({
	"@type": "VideoObject",
	"@id": `${site.url}/#demo`,
	name: lang === "en" ? "DramaPad demo: keyboard remote for Hongguo in iPhone Mirroring" : "剧控演示：在 Mac 上用键盘刷红果短剧",
	description:
		lang === "en"
			? "A 35-second screen recording: ↓ next episode, ↑ previous, → / ← seek, hold → for 2× speed, Space to pause, F to clear the screen, in iPhone Mirroring on a Mac."
			: "35 秒真实录屏：在 Mac 的 iPhone 镜像里，用 ↓ 下一集、↑ 上一集、→ / ← 快进后退、按住 → 2 倍速、空格暂停、F 清屏。换集瞬间做了慢放。",
	thumbnailUrl: abs("/demo/poster.jpg"),
	contentUrl: abs("/demo/demo.mp4"),
	uploadDate: "2026-12-04T00:00:00+08:00",
	duration: "PT35S",
	transcript:
		"按 ↓：下一集（第 10 集 → 第 11 集）。按 ↑：上一集。按 →：快进。按 ←：后退。按住 →：2 倍速播放，松开恢复。空格：暂停 / 继续。F：清屏 / 恢复界面。",
	inLanguage: "zh-CN",
});

export const sourceCode = () => ({
	"@type": "SoftwareSourceCode",
	"@id": `${site.url}/#source`,
	name: `${site.name} source code`,
	codeRepository: site.repoUrl,
	programmingLanguage: "Swift",
	license: "https://opensource.org/licenses/MIT",
	targetProduct: { "@id": `${site.url}/#app` },
});

export const faqPage = (items: QA[]) => ({
	"@type": "FAQPage",
	mainEntity: items.map((x) => ({ "@type": "Question", name: x.q, acceptedAnswer: { "@type": "Answer", text: x.a } })),
});

export const howTo = (lang: "zh-CN" | "en") => ({
	"@type": "HowTo",
	name: lang === "en" ? "Install DramaPad on a Mac" : "安装剧控",
	totalTime: "PT3M",
	step: (lang === "en"
		? [
				["Download", "Download the DMG and drag DramaPad into Applications."],
				["Allow it once", "If macOS can't verify the developer, open System Settings › Privacy & Security and click Open Anyway."],
				["Grant Accessibility", "Turn on DramaPad under System Settings › Privacy & Security › Accessibility."],
				["Try it", "Open iPhone Mirroring, play a drama in Hongguo, and press ↓."],
			]
		: [
				["下载", "下载 DMG，把「剧控」拖进「应用程序」。"],
				["放行一次", "提示无法验证开发者时，打开「系统设置 › 隐私与安全性」，点「仍要打开」。"],
				["打开辅助功能", "在「系统设置 › 隐私与安全性 › 辅助功能」里打开剧控。"],
				["试一下", "打开 iPhone 镜像，在红果里播放短剧，按一下 ↓。"],
			]
	).map(([name, text], i) => ({ "@type": "HowToStep", position: i + 1, name, text })),
});

export const breadcrumb = (items: [string, string][]) => ({
	"@type": "BreadcrumbList",
	itemListElement: items.map(([name, path], i) => ({ "@type": "ListItem", position: i + 1, name, item: abs(path) })),
});

export const website = () => ({
	"@type": "WebSite",
	"@id": `${site.url}/#site`,
	url: site.url,
	name: site.name,
	inLanguage: ["zh-CN", "en"],
	publisher: { "@id": `${site.companyUrl}/#org` },
});

export const graph = (...nodes: object[]) => JSON.stringify({ "@context": "https://schema.org", "@graph": nodes });
