# mirror-keys — 给 Claude Code 的交接文档

## 项目目标
把一个已经能用的 Hammerspoon 脚本做成小型开源工具：在 macOS 的「iPhone 镜像」
(iPhone Mirroring, bundle id `com.apple.ScreenContinuity`) 里，用键盘/鼠标侧键
刷竖屏短视频（最初针对「红果短剧」App 实测）。

## Swift 版（剧控 DramaPad，开源）
- 原生菜单栏 App，源码在 `Sources/DramaPad/`，`scripts/build-app.sh` 打包为 `build/DramaPad.app`（bundle id `com.hidawnllc.dramapad`，ad-hoc 签名，无 Developer ID）；`scripts/make-dmg.sh` 出 DMG。
- 仓库 `haoliucha/dramapad`（push 用 SSH 别名 `github.com-haoliucha`）；发布、DMG、官网部署都走 GitHub Actions。
- 官网源码在 `site/`，地址 `https://dramapad.hidawnllc.com`（Cloudflare，Hidawn LLC 账号）。SEO/GEO 记录在 `docs/growth/`。
- 名称：中文「剧控」与常用词「短剧控」接近，对外始终写成「剧控 DramaPad」。
- 发版：改 `CHANGELOG.md`（`## x.y.z · YYYY-MM-DD`）→ 推 `vX.Y.Z` 标签 → `release.yml` 分架构编译后用 lipo 合并成通用版，打 DMG、建 Release → 自动触发 `site.yml` 重建官网（版本号、DMG 自托管、SHA-256 都从 Release 读取）。
- 官网：改 `site/` 推到 main 即自动部署（Cloudflare，secret `CLOUDFLARE_API_TOKEN`），部署后自动推送 IndexNow。页面表在 `site/src/data/pages.ts`，事实只写在 `site/src/data/site.ts`，构建自检在 `site/scripts/check-site.mjs`。
- 演示视频：`site/public/demo/`（真实录屏 + 后期高亮），README 用 `docs/demo/demo.gif`。录制方法：发真实按键用 `CGEvent.post(.cghidEventTap)`；看画面要截 1 秒视频再抽帧（静态截图会让红果弹出「已截取纯净画面」）。
- 定位与文案规则见 `docs/growth/geo.md`：不与第三方红果客户端对比。
- 逻辑逐项移植自 Lua 版，参数集中在 `Settings.swift` 的 `AppProfile`（默认值 = 下文实测值）。
- 界面设计稿在 Claude Design 画布（见项目记忆），图标由 `scripts/render-icon.swift` 用 CoreGraphics 绘制（qlmanage 渲染 SVG 会带白底，不能用）。

## 当前状态
- `iphone_mirror_video.lua` 是作者正在使用的版本，已在真机上逐项实测通过。
- 作者机器上的安装方式：文件放在 `~/.hammerspoon/`，`init.lua` 末尾 `require("iphone_mirror_video")`。
- 运行环境：macOS + Hammerspoon（需辅助功能权限），罗技 MX Master 鼠标，机器上还装有 Mos、Karabiner-Elements。

## 快捷键（仅当 iPhone 镜像在前台时生效，事件会被吞掉不传给 iPhone）
| 按键 | 作用 | 实现 |
|---|---|---|
| ↓ / ↑ | 下一集 / 上一集 | 20 个像素滚动事件，每个 40px，间隔 15ms |
| 短按 → / ← | 快进 / 后退约 5 秒 | 在进度条上按下并拖一小段（相对拖动） |
| 按住 → (>0.3s) | 2 倍速 | 在窗口右侧 85% 处按住鼠标左键 |
| 按住 ← | 连续后退 | 每 0.6s 执行一次后退 |
| 空格 | 暂停/播放 | 单击窗口中部 (0.5, 0.45) |
| F | 清屏全屏开关 | 单击右下角按钮 (0.862, 0.912) |
| MX 侧键 3/4 | 下一集/上一集 | otherMouseDown buttonNumber |
| Ctrl+Option+M | 开关整套快捷键 | 方便在 iPhone 里打字 |

## 实测得出的关键结论（别重复踩坑）
1. **iPhone 镜像对滚动事件的处理**
   - 普通鼠标滚轮发的是离散滚动（Apple TN3210：scroll-wheel mouse → `.discrete`），短视频翻页时灵时不灵。
   - 用 Hammerspoon 发 `line` 单位的离散滚动：**完全无反应**。
   - 发带 phase 的触控板式连续滚动（MayBegin/Began/Changed/Ended + isContinuous=1）：
     画面 1:1 跟手，但 **Ended 不被识别**，表现为"手指没松开"——画面停在两集中间、视频暂停；
     下一次手势开始时才把上一次"松开"。补发 momentum、Cancelled、`hs.eventtap.event.newGesture`
     的 begin/end 包裹都**无效**。
   - ✅ **可行方案**：不带 phase、不设 continuous 的 `pixel` 单位滚动，连续 20 次 × 40px。
     一次恰好翻一页且自动对齐，正反方向都稳定。`nextDirection = -1` 表示负 dy = 下一集。
2. **鼠标拖动**：用于翻页无效；但在**进度条**上有效，且是**相对拖动**（在条上任意位置按下，
   按拖动距离从当前进度移动），拖动时 App 会显示 `00:38 / 00:47` 这样的时间。
   - 脚本读不到每集时长，所以用 `episodeSecs`（当前 38）换算距离，实测约 4.5～5 秒。
   - 进度条在窗口高度 0.876 处，横向约 0.04～0.92。
3. **红果的手势语义**：长按中间 = 分享/设置菜单；长按右侧 = 2 倍速；**双击 = 点赞**（测试时误点过）。
4. 所有坐标都用窗口相对比例（`hs.window:frame()`），窗口被挪动/缩放也能用。
5. 作者原 `init.lua` 有 pathwatcher 自动重载，曾因往 `~/.hammerspoon/` 写日志导致无限重载；
   已改为只在 `.lua` 变化时重载。**不要往配置目录写日志文件。**
6. 调试日志曾记录所有按键，涉及隐私，开源版不要默认记录按键。

## 做成开源工具时建议考虑
- 按 App 区分的配置（不同短视频 App 的按钮位置、长按语义不同），把坐标比例放进配置表。
- 可配置的按键映射；做成 Hammerspoon Spoon（`MirrorKeys.spoon`）方便安装。
- 自动校准：进度条/按钮位置、`episodeSecs`（或尝试读出时长）。
- README：安装 Hammerspoon、辅助功能权限、Logi Options+ 侧键映射说明、已知限制。
- 许可证（如 MIT）。
