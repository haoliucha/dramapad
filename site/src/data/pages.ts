// 唯一的「可收录页面表」：sitemap.xml、llms.txt、llms-full.txt、页面上的更新日期都从这里生成。
// 新增页面只改这一处。
export interface PageEntry {
	path: string;
	lang: "zh-CN" | "en";
	alt?: string; // 另一种语言的对应页面
	updated: string;
	priority: number;
	title: string;
	summary: string;
}

export const pages: PageEntry[] = [
	{ path: "/", lang: "zh-CN", alt: "/en", updated: "2026-12-04", priority: 1.0,
		title: "剧控 DramaPad：在 Mac 上刷红果（iPhone 镜像 + 剧控）",
		summary: "免费开源的 Mac 小工具：用 iPhone 镜像在 Mac 上看红果短剧时，方向键就是遥控器。" },
	{ path: "/download", lang: "zh-CN", alt: "/en/download", updated: "2026-12-04", priority: 0.9,
		title: "下载与安装剧控",
		summary: "下载 DMG、第一次打开时放行、打开辅助功能权限，三步装好；附系统要求和校验值。" },
	{ path: "/watch-on-mac", lang: "zh-CN", updated: "2026-12-04", priority: 0.9,
		title: "红果短剧有电脑版吗？在电脑上看的几种方法",
		summary: "红果没有 Mac 版；Mac 上用 iPhone 镜像（可配剧控键盘遥控），也可以隔空播放；Windows 11 用微软商店版。" },
	{ path: "/guide", lang: "zh-CN", updated: "2026-12-04", priority: 0.8,
		title: "怎么在 Mac 上看红果短剧：iPhone 镜像 + 剧控使用说明",
		summary: "从打开 iPhone 镜像到用键盘刷剧的完整步骤，全部按键说明，以及 iPhone 镜像自带的快捷键。" },
	{ path: "/faq", lang: "zh-CN", alt: "/en/faq", updated: "2026-12-04", priority: 0.8,
		title: "剧控常见问题",
		summary: "安全吗、会影响账号吗、为什么要辅助功能权限、Windows 能用吗、红果改版了怎么办等问题。" },
	{ path: "/apps", lang: "zh-CN", updated: "2026-12-04", priority: 0.5,
		title: "剧控支持的 App",
		summary: "目前支持红果短剧；只收录没有 Mac 版、只能在手机上看的短剧 App。" },
	{ path: "/privacy", lang: "zh-CN", updated: "2026-12-04", priority: 0.4,
		title: "剧控隐私说明",
		summary: "剧控不联网、不收集数据、不记录按键，没有账号。" },
	{ path: "/about", lang: "zh-CN", updated: "2026-12-04", priority: 0.4,
		title: "关于剧控",
		summary: "剧控由 Hidawn LLC 开发，MIT 开源；与红果短剧、字节跳动、Apple 无关；名称说明。" },
	{ path: "/changelog", lang: "zh-CN", updated: "2026-12-04", priority: 0.5,
		title: "剧控更新记录",
		summary: "每个版本的变化。" },
	{ path: "/en", lang: "en", alt: "/", updated: "2026-12-04", priority: 0.7,
		title: "DramaPad: watch Hongguo short dramas on your Mac with iPhone Mirroring",
		summary: "A free, open-source Mac menu-bar app that turns your arrow keys into a remote for short-drama apps in iPhone Mirroring." },
	{ path: "/en/download", lang: "en", alt: "/download", updated: "2026-12-04", priority: 0.6,
		title: "Download and install DramaPad",
		summary: "Download the DMG, allow it once in Privacy & Security, grant Accessibility access." },
	{ path: "/en/faq", lang: "en", alt: "/faq", updated: "2026-12-04", priority: 0.5,
		title: "DramaPad FAQ",
		summary: "Safety, permissions, accounts, Windows and supported apps." },
];

export const pageFor = (path: string) => pages.find((p) => p.path === path)!;
