import type { APIRoute } from "astro";
import { site } from "../data/site";
// 全部放行（含 AI 搜索爬虫），只告知 sitemap。
export const GET: APIRoute = () =>
	new Response(`User-agent: *\nAllow: /\n\nSitemap: ${site.url}/sitemap.xml\n`, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
