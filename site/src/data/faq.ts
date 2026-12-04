// FAQ 同时用于 /faq 页面、首页摘录和 FAQPage JSON-LD。回答第一句就给结论（AI 最容易摘这一句）。
export interface QA { q: string; a: string }

export const faqZh: QA[] = [
	{ q: "剧控是什么？", a: "剧控（DramaPad）是一个免费开源的 Mac 菜单栏小工具。在 Mac 上用 iPhone 镜像看红果短剧时，它把方向键变成遥控器：↓ 下一集，→ 快进，按住 → 2 倍速，空格暂停。" },
	{ q: "怎么在 Mac 上看红果短剧？", a: "用 macOS 自带的 iPhone 镜像，把 iPhone 上的红果短剧显示在 Mac 屏幕上，再装上剧控，就能用键盘翻集、快进、倍速。红果没有 Mac 版，App Store 上只支持 iPhone 和 iPad。" },
	{ q: "需要另外装红果吗？", a: "不用。看的就是你 iPhone 上的红果 App，剧控只负责把键盘变成遥控器。" },
	{ q: "会影响我的红果账号吗？", a: "不会碰你的账号。剧控不登录、不读取任何账号信息，只是在镜像窗口里模拟滑动和点击；账号、追剧进度、收藏都还是手机上那一套。" },
	{ q: "剧控安全吗？会记录我的按键吗？", a: "安全，不记录按键。剧控没有任何网络请求，不收集数据；只在 iPhone 镜像在前台时接管几个键，其余按键原样放行。源码全部公开在 GitHub。" },
	{ q: "为什么需要「辅助功能」权限？", a: "要在镜像窗口前台时拦下方向键，并把它翻译成镜像窗口能识别的滑动和点击，macOS 要求这个权限。不授权的话剧控无法工作。" },
	{ q: "第一次打开提示「无法验证开发者」怎么办？", a: "放行一次就好：打开「系统设置 › 隐私与安全性」，滚到底部点「仍要打开」。原因是剧控暂未购买 Apple 开发者证书。也可以在终端执行 xattr -dr com.apple.quarantine /Applications/DramaPad.app。" },
	{ q: "Windows 能用吗？", a: "不能。iPhone 镜像只有 Mac 有。Windows 11 可以在微软商店搜「红果免费短剧」直接安装。" },
	{ q: "需要什么系统？", a: "macOS 15 或更新（Apple 芯片或带 T2 芯片的 Mac），iOS 18 或更新的 iPhone。iPhone 镜像目前在欧盟地区不可用。" },
	{ q: "在 iPhone 里打字时方向键被占用了怎么办？", a: "按 ⌃⌥M（Control + Option + M）可以一键暂停所有快捷键，再按一次恢复。" },
	{ q: "红果改版了，按键不灵怎么办？", a: "到 GitHub 提 issue，我们会更新按钮位置。目前还没有校准功能。" },
	{ q: "快进一次是几秒？", a: "不固定，大约是一集长度的 1/8。剧控读不到每集时长，是按进度条比例拖动的：40 秒的集约跳 5 秒，2 分钟的集约跳 15 秒。" },
	{ q: "支持抖音吗？", a: "不支持。抖音已经有 Mac 版，直接用就好。剧控只收录没有 Mac 版、只能在手机上看的短剧 App，目前是红果短剧。" },
	{ q: "剧控收费吗？", a: "完全免费，MIT 开源许可证，没有广告和内购。" },
];

export const faqEn: QA[] = [
	{ q: "What is DramaPad?", a: "DramaPad (剧控) is a free, open-source macOS menu-bar app. When you watch Hongguo short dramas on your Mac through iPhone Mirroring, it turns the arrow keys into a remote: ↓ next episode, → skip ahead, hold → for 2× speed, Space to pause." },
	{ q: "How can I watch Hongguo (红果短剧) on a Mac?", a: "Use Apple's iPhone Mirroring to show the Hongguo app from your iPhone on your Mac, then install DramaPad to control playback from the keyboard. Hongguo has no Mac app; its App Store listing supports only iPhone and iPad." },
	{ q: "How far does → skip?", a: "About one eighth of the episode. DramaPad cannot read the episode length, so it drags the progress bar proportionally: about 5 s on a 40-second episode, about 15 s on a 2-minute one." },
	{ q: "Is it safe? Does it log my keystrokes?", a: "No logging. DramaPad makes no network requests and stores no keystrokes. It only handles a few keys while iPhone Mirroring is frontmost; every other key passes through. The source code is public." },
	{ q: "Why does it need Accessibility access?", a: "macOS requires it to intercept the arrow keys and turn them into the swipes and clicks iPhone Mirroring understands." },
	{ q: "macOS says it can't verify the developer.", a: "DramaPad is not notarized yet. Open System Settings › Privacy & Security, scroll down and click Open Anyway." },
	{ q: "Does it work on Windows?", a: "No. iPhone Mirroring is Mac-only. On Windows 11, search for 红果免费短剧 in the Microsoft Store." },
	{ q: "Is it free?", a: "Yes. MIT-licensed, no ads, no in-app purchases." },
];
