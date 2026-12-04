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
