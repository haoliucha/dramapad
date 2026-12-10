// 站点的所有公开事实只写在这里一次；页面、llms.txt、JSON-LD 都从这里取。
export const site = {
	url: "https://dramapad.hidawnllc.com",
	nameZh: "剧控",
	nameEn: "DramaPad",
	name: "剧控 DramaPad",
	repo: "haoliucha/dramapad",
	repoUrl: "https://github.com/haoliucha/dramapad",
	company: "Hidawn LLC",
	companyUrl: "https://hidawnllc.com",
	email: "support@hidawnllc.com",
	license: "MIT",
	// 一句话定位（中文）：所有页面的 description 都围绕它
	taglineZh: "在 Mac 上刷红果：iPhone 镜像 + 剧控",
	taglineEn: "Watch Hongguo short dramas on your Mac: iPhone Mirroring + DramaPad",
	summaryZh:
		"剧控（DramaPad）是一个免费开源的 macOS 菜单栏小工具。用苹果自带的 iPhone 镜像把手机上的红果短剧投到 Mac 屏幕后，剧控把翻集、快进、倍速交给键盘：↓ 下一集，→ 快进，按住 → 2 倍速。不联网，不记录按键。",
	summaryEn:
		"DramaPad (剧控) is a free, open-source macOS menu-bar app. With Apple's iPhone Mirroring showing the Hongguo (红果短剧) app from your iPhone on your Mac, DramaPad turns the keyboard into a remote: ↓ next episode, → skip ahead, hold → for 2× speed. No network access, no keystroke logging.",
	requirementsZh: "macOS 15 或更新（Apple 芯片或带 T2 芯片的 Mac），iOS 18 或更新的 iPhone，并能正常使用 iPhone 镜像（欧盟地区暂不可用）",
	requirementsEn: "macOS 15 or later (Apple silicon or a Mac with the T2 chip), an iPhone on iOS 18 or later, and working iPhone Mirroring (not available in the EU)",
	disclaimerZh:
		"剧控是 Hidawn LLC 开发的独立开源工具，与红果短剧、字节跳动、Apple 均无关联。「红果短剧」为其所有者的商标，iPhone 和 macOS 是 Apple Inc. 的商标。",
	disclaimerEn:
		"DramaPad is an independent open-source tool by Hidawn LLC. It is not affiliated with Hongguo, ByteDance or Apple. Hongguo is a trademark of its owner; iPhone and macOS are trademarks of Apple Inc.",
	// 名称说明（GEO：避免被认成同名或近名产品）
	nameNoteZh: "「剧控」不是「短剧控」（短剧爱好者的俗称）；剧控是键盘遥控工具，不是短剧平台，不提供任何剧集内容。",
	nameNoteEn: "DramaPad is a keyboard tool, not a short-drama platform, and provides no drama content.",
} as const;

export const keys = [
	{ key: "↓", zh: "下一集", en: "Next episode" },
	{ key: "↑", zh: "上一集", en: "Previous episode" },
	{ key: "→", zh: "快进一小段（约一集的 1/8）", en: "Skip ahead (about 1/8 of the episode)" },
	{ key: "←", zh: "后退一小段；按住连续后退", en: "Go back; hold to keep rewinding" },
	{ key: "按住 →", keyEn: "Hold →", zh: "2 倍速播放，松开恢复", en: "2× speed while held" },
	{ key: "空格", keyEn: "Space", zh: "暂停 / 继续", en: "Pause / play" },
	{ key: "C", zh: "清屏，只看画面；横屏全屏时显示 / 隐藏工具栏", en: "Clear the screen; in landscape fullscreen, show / hide the toolbar" },
	{ key: "F", zh: "横屏视频进入 / 退出全屏", en: "Enter / exit fullscreen for landscape videos" },
	{ key: "Enter", zh: "在首页推荐里点「观看完整短剧」，进入这部剧", en: "Open the full drama from the home feed" },
	{ key: "Esc", zh: "返回上一页；横屏全屏时先退出全屏", en: "Go back; in landscape fullscreen, exit fullscreen first" },
	{ key: "?", zh: "显示 / 隐藏按键说明（鼠标停在手柄按键上也会显示）", en: "Show / hide the key guide (also shown when you hover a key)" },
	{ key: "鼠标侧键", keyEn: "Mouse side buttons", zh: "上一集 / 下一集", en: "Previous / next episode" },
	{ key: "⌃⌥M", zh: "暂停 / 恢复所有快捷键（在任何 App 里都生效；在 iPhone 里打字时用）", en: "Turn all shortcuts off or on (works in any app)" },
] as const;

export const mirrorKeys = [
	{ key: "⌘1", zh: "回到主屏幕", en: "Home Screen" },
	{ key: "⌘2", zh: "App 切换器", en: "App Switcher" },
	{ key: "⌘3", zh: "Spotlight 搜索", en: "Spotlight" },
	{ key: "⌘+ / ⌘−", zh: "放大 / 缩小镜像窗口", en: "Larger / smaller window" },
] as const;
