# 剧控 SEO / GEO 运营手册

参考 `douk-web/docs/growth/seo-geo-playbook.md`（DouDown 的经验），这里只记剧控自己的做法、数据和待办。

## 定位与说法（所有站外内容都按这个口径）

- 一句话：**在 Mac 上刷红果：iPhone 镜像 + 剧控**。
- 名称对外一律写「剧控 DramaPad」，不单写「剧控」。原因是「短剧控」是常用词，单写会被淹没。
- 不和第三方「红果电脑版」客户端做对比（作者决定，2026-12-04）。正当性靠讲清楚工作原理来体现：看的是你手机上的官方 App，剧控只是键盘遥控器。
- 限制要主动写：只支持 Mac；欧盟用不了；未公证，需要「仍要打开」；快进秒数是估算值。

## 已经做完的（上线即有）

| 项目 | 位置 | 比 DouDown 好在哪 |
|---|---|---|
| 一张页面表驱动 sitemap、llms.txt、llms-full.txt、页面更新日期 | `site/src/data/pages.ts` | 同样做法，从第 1 天起就有 |
| 版本号、下载链接、文件大小、SHA-256 在构建时从 GitHub Release 读取 | `site/src/lib/release.ts` | 从源头避免 AI 引用过期版本 |
| 每次发版自动重建官网 | `release.yml` → `site.yml` | 版本信息不靠人工同步 |
| DMG 由官网自托管，GitHub 作为备用 | `site.yml` 下载到 `public/dl/` | 国内用户不用访问 GitHub |
| 不加载任何外部资源（字体、脚本、统计都没有） | CSP + `check-site.mjs` | 国内打开速度稳定 |
| JSON-LD：SoftwareApplication（免费 offer、版本、文件大小）、VideoObject（含文字稿）、FAQPage、HowTo、BreadcrumbList、AboutPage | `site/src/lib/jsonld.ts` | 多了视频与文字稿 |
| video sitemap（首页和英文首页） | `/sitemap.xml` | DouDown 没有视频 |
| 中英双语 + hreflang | `/` 与 `/en` 等 | 同时覆盖国内外的 AI |
| 每页 H1 下面紧跟 2～3 句的直接回答（`.answer`） | 所有正文页 | 同样做法 |
| 名称说明、免责声明 | `/about`、llms.txt、页脚 | 上线前就写好，不用出事后再补 |
| IndexNow 每次部署自动推送 | `site.yml` | 自动化，不靠手动 |
| robots 全部放行（包括 AI 爬虫） | `/robots.txt` | — |
| GitHub 仓库的 description、homepage、topics、README（含 GIF） | `haoliucha/dramapad` | GitHub 本身就是被收录的第三方来源 |
| 母站 hidawnllc.com 的产品页、llms.txt、里程碑 | `jisumanbu/hidawn-site` | 实体关联：公司 → 产品 |

## 需要作者本人完成（要登录各平台后台）

- [ ] **Google Search Console**：添加 `dramapad.hidawnllc.com`。如果 `hidawnllc.com` 已经用 DNS 方式验证过整个域，子域会自动包含。然后提交 `https://dramapad.hidawnllc.com/sitemap.xml`。
- [ ] **Bing Webmaster Tools**：可以直接从 Google Search Console 导入，然后提交 sitemap。IndexNow 已经自动推送。
- [ ] **百度搜索资源平台**：添加站点，选文件验证（把验证文件放进 `site/public/` 后提交，CI 会自动部署），再提交 sitemap。百度对新站配额低，主要还是靠中文外链（见下文分发）。
- [ ] **360 站长平台**：同上，文件验证。
- [ ] **Brave**：<https://search.brave.com/submit-url> 逐个提交首页、`/download`、`/guide`、`/faq`（不需要登录）。
- [ ] **Cloudflare Web Analytics**（可选）：在 Cloudflare 后台为子域开启。用手动站点令牌的话需要放宽 CSP（`script-src` 加 `static.cloudflareinsights.com`、`connect-src` 加 `cloudflareinsights.com`）。目前先用 Cloudflare 自带的请求统计和 GitHub 下载计数。

## 问题 → 页面映射表

监测之前先确认每个问题都有页面能回答。

| 用户会问 AI 的问题 | 回答它的页面 |
|---|---|
| 红果短剧有电脑版 / Mac 版吗？ | `/guide`（第一句：没有官方 Mac 版，用 iPhone 镜像） |
| Mac 怎么看红果短剧？ | `/guide`、首页 |
| iPhone 镜像怎么用键盘控制 / 有快捷键吗？ | `/guide`（剧控按键 + 镜像自带快捷键两张表） |
| 剧控 / DramaPad 是什么？安全吗？ | 首页、`/faq`、`/privacy`、`/about` |
| 剧控怎么安装，提示无法验证开发者怎么办？ | `/download` |
| iPhone 镜像看短剧怎么 2 倍速 / 怎么翻集？ | `/guide`、首页演示视频 |
| Windows 能用吗？ | `/faq` |
| 支持哪些短剧 App？ | `/apps` |

内容缺口：英文页面只有首页、下载、FAQ 三页；`/guide` 还没有英文版。等英文流量起来再补。

## GEO 监测（每两周一次）

问题集（★ 为核心问题，每个平台问 3 次）：

- 品牌：★剧控 DramaPad 是什么；剧控安全吗；dramapad.hidawnllc.com 是什么网站
- 品类：★Mac 怎么看红果短剧；★红果短剧有 Mac 版吗；iPhone 镜像能用键盘控制吗；Mac 上刷短剧的工具
- 场景：iPhone 镜像看短剧怎么快进 / 2 倍速；iPhone 镜像怎么翻下一集
- 英文：How to watch Hongguo on Mac；iPhone Mirroring keyboard shortcuts for short dramas

平台：ChatGPT、Perplexity、Google AI Overview、Claude、DeepSeek、Kimi、豆包、千问、元宝、文心。

记录方式：结果分 4 级（未提及 / 提及有错 / 提及准确 / 推荐），同时记下被引用的域名。**被反复引用的第三方域名，就是下一步要去发内容的地方。** 记录文件：`docs/growth/geo-log.md`（每次一节，按日期）。

## 数据

- **下载量**：
  - GitHub 下载数：`gh api repos/haoliucha/dramapad/releases --jq '.[] | {tag: .tag_name, dl: [.assets[] | select(.name|endswith(".dmg")) | .download_count]}'`
  - 官网自托管的下载：在 Cloudflare → Workers → `dramapad-site` 的请求统计里看 `/dl/*` 路径。
- **来源**：站外链接一律带 `?utm_source=<平台>`。官网是纯静态站，不存 UTM，统计全看 Cloudflare 日志和平台自己的数据。
- **爬虫核验**：Cloudflare 后台 → Security → Bots，按官方 IP 段核验，参考 playbook 第四节。

## 站外分发

草稿在 `docs/growth/launch-posts.md`，由作者本人发布。顺序建议：

1. V2EX
2. 即刻
3. 小红书
4. 少数派
5. B 站：发演示视频
6. Reddit r/macapps
7. Product Hunt

发完把链接记到 `docs/growth/geo-log.md`。
