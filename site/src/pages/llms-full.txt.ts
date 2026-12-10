// llms-full.txt：FAQ 与使用说明的全文，方便 AI 一次读完。
import type { APIRoute } from "astro";
import { faqZh, faqEn } from "../data/faq";
import { site, keys, mirrorKeys } from "../data/site";
import { changelog } from "../lib/changelog";

export const GET: APIRoute = () => {
	const body = [
		`# ${site.name}：完整说明`,
		"",
		site.summaryZh,
		"",
		"## 怎么在 Mac 上看红果短剧",
		"",
		"红果短剧没有官方 Mac 版。用 macOS 15 起自带的 iPhone 镜像，可以把 iPhone 上的红果显示在 Mac 屏幕上（Mac 和 iPhone 登录同一个 Apple 账户，iPhone 锁屏放在旁边）。再装上剧控，就能用键盘控制播放。",
		"",
		"## 电脑上看红果的几种方法",
		"",
		"- iPhone 镜像 + 剧控：Mac（macOS 15+）+ iPhone（iOS 18+），键盘控制，适合连续刷剧。",
		"- 只用 iPhone 镜像：用鼠标或触控板模拟手指操作。",
		"- 隔空播放（AirPlay）把 iPhone 屏幕投到 Mac（macOS 12+）：只能看，操作在手机上。",
		"- Windows 11：在微软商店搜「红果免费短剧」。",
		"- 红果短剧在 App Store 上只支持 iPhone 和 iPad，没有 Mac 版（2026-12 核实）。",
		"",
		"## 安装剧控",
		"",
		"1. 下载 DMG（https://dramapad.hidawnllc.com/download），把剧控拖进「应用程序」。",
		"2. 第一次打开如提示无法验证开发者：打开「系统设置 › 隐私与安全性」，滚到底部点「仍要打开」；或在终端执行 xattr -dr com.apple.quarantine /Applications/DramaPad.app。原因是剧控暂未购买 Apple 开发者证书。",
		"3. 在「系统设置 › 隐私与安全性 › 辅助功能」里打开剧控。",
		"4. 打开 iPhone 镜像，在红果里播放短剧，按 ↓ 翻到下一集即装好。",
		"5. 更新：用新版本覆盖「应用程序」里的旧版；如果快捷键失效，到「辅助功能」里删除剧控再重新添加。",
		"",
		"## 隐私",
		"",
		"剧控没有任何网络请求。按键会经过剧控，但它只在 iPhone 镜像位于前台时接管方向键、空格、C、F、Enter、Esc、? 和鼠标侧键，其余按键立即放行，不保存、不上传；⌃⌥M（开关快捷键）在任何 App 里都会被拦下。快进、2 倍速时鼠标指针会短暂移进镜像窗口，操作后复位。",
		"",
		"## 剧控按键",
		"",
		...keys.map((k) => `- ${k.key}：${k.zh}`),
		"",
		"## iPhone 镜像自带快捷键（剧控不拦截）",
		"",
		...mirrorKeys.map((k) => `- ${k.key}：${k.zh}`),
		"",
		"## 常见问题",
		"",
		...faqZh.flatMap((x) => [`### ${x.q}`, "", x.a, ""]),
		"## FAQ (English)",
		"",
		...faqEn.flatMap((x) => [`### ${x.q}`, "", x.a, ""]),
		"## 更新记录",
		"",
		...changelog().flatMap((e) => [`### ${e.version}（${e.date}）`, "", e.summary, ...e.items.map((i) => `- ${i}`), ""]),
	].join("\n");
	return new Response(body, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
};
