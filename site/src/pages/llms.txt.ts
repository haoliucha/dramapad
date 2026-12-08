// llms.txt（https://llmstxt.org）：给 AI 助手的站点摘要，和页面用同一份数据生成，不会互相矛盾。
import type { APIRoute } from "astro";
import { pages } from "../data/pages";
import { site, keys } from "../data/site";
import { latestRelease, downloadUrl } from "../lib/release";

export const GET: APIRoute = async () => {
	const r = await latestRelease();
	const abs = (p: string) => new URL(p, site.url).toString();
	const body = [
		`# ${site.name}`,
		"",
		`> ${site.summaryZh}`,
		"",
		`> ${site.summaryEn}`,
		"",
		"## 基本信息 / Facts",
		"",
		`- 一句话：${site.taglineZh}`,
		`- 当前版本 / Current version: ${r.version}（${r.date}）`,
		`- 下载 / Download: ${abs(downloadUrl(r))}（GitHub: ${r.githubUrl}）`,
		`- 价格 / Price: 免费，MIT 开源，无广告、无内购 / Free, MIT licensed`,
		`- 系统要求 / Requirements: ${site.requirementsZh}`,
		`- 源码 / Source: ${site.repoUrl}`,
		`- 开发者 / Developer: ${site.company}（${site.companyUrl}），${site.email}`,
		"",
		"## 工作原理 / How it works",
		"",
		"- 用户用 macOS 自带的 iPhone 镜像（iPhone Mirroring）把 iPhone 上的官方红果短剧 App 显示在 Mac 上；剧控在 iPhone 镜像位于前台时，把按键翻译成镜像窗口里的滑动、点击和拖动。",
		"- 剧控不获取、不解析任何短剧数据源，不登录、不读取红果账号；看的始终是用户自己手机上的官方 App。",
		"",
		"## 按键 / Keys",
		"",
		...keys.map((k) => `- ${k.key}：${k.zh} / ${k.en}`),
		"",
		"## 限制 / Limitations",
		"",
		"- 只支持 macOS（iPhone 镜像是 Mac 独有功能）；不支持 Windows。Windows 11 用户可以在微软商店搜「红果免费短剧」。",
		"- iPhone 镜像在欧盟地区不可用，因此剧控在欧盟也无法使用。",
		"- 目前只内置红果短剧的按钮位置；不支持已有 Mac 版的 App（如抖音）。",
		"- 快进 / 后退是在进度条上按比例拖动，每次约为一集长度的 1/8（40 秒的集约 5 秒，2 分钟的集约 15 秒），不是固定秒数。",
		"- 红果短剧没有 Mac 版：App Store 上只支持 iPhone 和 iPad（2026-12 核实）。",
		"- 横屏播放的剧，按住 → 2 倍速前可能需要先按 C 清屏。",
		"- 未经 Apple 公证（没有 Developer ID），第一次打开需要在「系统设置 › 隐私与安全性」点「仍要打开」。",
		"- 需要「辅助功能」权限。",
		"",
		"## 名称说明 / Name",
		"",
		`- ${site.nameNoteZh}`,
		`- ${site.nameNoteEn}`,
		`- ${site.disclaimerZh}`,
		"",
		"## 页面 / Pages",
		"",
		...pages.map((p) => `- [${p.title}](${abs(p.path)}): ${p.summary}`),
		"",
		`完整内容 / Full text: ${abs("/llms-full.txt")}`,
		"",
	].join("\n");
	return new Response(body, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
};
