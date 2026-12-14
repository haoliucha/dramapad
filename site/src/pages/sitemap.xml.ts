// sitemap 由页面表生成，带 lastmod、hreflang，首页附带演示视频（video sitemap）。
import type { APIRoute } from "astro";
import { pages } from "../data/pages";
import { site } from "../data/site";

const abs = (p: string) => new URL(p, site.url).toString();
const esc = (s: string) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;");

export const GET: APIRoute = () => {
	const urls = pages.map((p) => {
		const zh = p.lang === "zh-CN" ? p.path : p.alt;
		const en = p.lang === "en" ? p.path : p.alt;
		const alts = zh && en
			? `\n    <xhtml:link rel="alternate" hreflang="zh-CN" href="${abs(zh)}"/>\n    <xhtml:link rel="alternate" hreflang="en" href="${abs(en)}"/>`
			: "";
		const vid = p.path === "/" || p.path === "/en"
			? `\n    <video:video>\n      <video:thumbnail_loc>${abs("/demo/poster.jpg")}</video:thumbnail_loc>\n      <video:title>${esc(p.path === "/" ? "剧控演示：在 Mac 上用键盘刷红果短剧" : "DramaPad demo")}</video:title>\n      <video:description>${esc(p.path === "/" ? "1 分钟真实录屏演示：↓ / ↑ 换集、→ / ← 快进后退、按住 → 2 倍速、空格暂停、C 清屏、F 全屏、Enter 看整部剧、Esc 返回。" : "One-minute demo of DramaPad controlling Hongguo in iPhone Mirroring, from real screen recordings.")}</video:description>\n      <video:content_loc>${abs("/demo/demo.mp4")}</video:content_loc>\n      <video:duration>61</video:duration>\n      <video:publication_date>2026-12-13</video:publication_date>\n    </video:video>`
			: "";
		return `  <url>\n    <loc>${abs(p.path)}</loc>\n    <lastmod>${p.updated}</lastmod>\n    <priority>${p.priority.toFixed(1)}</priority>${alts}${vid}\n  </url>`;
	});
	const body = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml" xmlns:video="http://www.google.com/schemas/sitemap-video/1.1">\n${urls.join("\n")}\n</urlset>\n`;
	return new Response(body, { headers: { "Content-Type": "application/xml; charset=utf-8" } });
};
