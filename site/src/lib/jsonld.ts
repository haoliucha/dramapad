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
			? "A one-minute demo built from real screen recordings of iPhone Mirroring on a Mac: ↓ / ↑ change episodes, → / ← seek, hold → for 2× speed, Space pauses, C clears the screen, F goes fullscreen, Enter opens the full drama, Esc goes back, ? shows the key guide."
			: "1 分钟演示，全部来自真实录屏：在 Mac 的 iPhone 镜像里，↓ / ↑ 换集，→ / ← 快进后退，按住 → 2 倍速，空格暂停，C 清屏，F 横屏全屏，Enter 进入整部剧，Esc 返回，? 看按键说明。",
	thumbnailUrl: abs("/demo/poster.jpg"),
	contentUrl: abs("/demo/demo.mp4"),
	uploadDate: "2026-12-13T00:00:00+08:00",
	duration: "PT61S",
	transcript:
		"↓ 下一集：左上角从第 3 集变成第 4 集。↑ 上一集。→ 快进一小段，← 后退一小段。按住 →：2 倍速播放，松开恢复。空格：暂停 / 继续。C：清屏 / 恢复。F：横屏剧全屏。Enter：从首页推荐进入整部剧；Esc：返回。?：显示按键说明。",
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
