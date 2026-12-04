# 发布帖草稿

由作者本人发布。写法原则：独立开发者的真实经历，讲清做法和限制，不吹、不和第三方客户端对比。每条链接都带 `utm_source`。

---

## V2EX（节点：分享创造）

**标题**：做了个小工具：在 Mac 上用 iPhone 镜像刷红果短剧，方向键当遥控器（免费开源）

最近在 Mac 上用 iPhone 镜像看红果短剧，发现最难受的不是看，而是操作。iPhone 镜像是为手指设计的，换成鼠标就很别扭：

- 滚轮翻集时灵时不灵，经常卡在两集中间；
- 进度条太细，想跳过几秒，一拖就是半集；
- 2 倍速要一直按住屏幕右边；
- 点屏幕中间暂停，手一快就变成双击点赞。

所以写了个菜单栏小工具「剧控 DramaPad」，只在 iPhone 镜像在前台时接管几个键：

- ↓ / ↑ 下一集 / 上一集
- → / ← 快进 / 后退几秒
- 按住 → 2 倍速，松开恢复
- 空格暂停，F 清屏，鼠标侧键也能翻集

几个实测出来的坑，可能对做类似东西的人有用：

- iPhone 镜像对带 phase 的触控板式滚动，不认 Ended 事件，画面会停在两集中间；离散的 line 滚动则完全没反应。最后可行的是不带 phase 的 pixel 滚动，连续 20 次、每次 40px，正好翻一页。
- 鼠标拖动没法翻页，但在进度条上拖是相对拖动，可以拿来做快进。

看的是你手机上的官方红果 App，账号和追剧进度都不变。剧控不联网、不记录按键，Swift 写的，MIT 开源。还没买 Apple 开发者证书，第一次打开要在「隐私与安全性」里点一下「仍要打开」。

- 官网 + 35 秒演示：https://dramapad.hidawnllc.com/?utm_source=v2ex
- 源码：https://github.com/haoliucha/dramapad

要求 macOS 15 + iOS 18，欧盟地区用不了 iPhone 镜像。欢迎提 issue。

---

## 即刻（圈子：独立开发 / 一人公司 / Mac 效率）

在 Mac 上刷红果短剧的正确姿势：iPhone 镜像 + 剧控。

iPhone 镜像能把手机上的红果投到 Mac 上，但用鼠标翻集、快进、倍速都很别扭。所以做了个免费开源的小工具「剧控」：↓ 下一集，→ 快进，按住 → 2 倍速，空格暂停。只在镜像窗口前台时生效，不联网，不记录按键。

35 秒演示 👉 https://dramapad.hidawnllc.com/?utm_source=jike

---

## 小红书

**标题**：Mac 上刷红果短剧，键盘当遥控器🎮

**正文**：
用 Mac 自带的 iPhone 镜像，就能在电脑大屏上看红果短剧，手机锁屏放一边就行～

但用鼠标翻集、快进太难受了，于是自己做了个免费小工具「剧控 DramaPad」：
⬇️ 下一集
➡️ 快进，按住 = 2 倍速
空格 暂停
F 清屏只看画面

✅ 免费开源，不联网
✅ 看的是你手机上的官方红果，追剧进度不变
⚠️ 需要 macOS 15 + iOS 18

官网搜「剧控 DramaPad」，或 dramapad.hidawnllc.com

**标签**：#Mac效率工具 #红果短剧 #iPhone镜像 #Mac软件推荐 #短剧

**配图**：演示视频的 GIF（`docs/demo/demo.gif`），首页截图（`site/public/img/hero.jpg`）

---

## 少数派（Matrix 投稿）

**标题**：用 iPhone 镜像在 Mac 上刷短剧，我写了个键盘遥控器

**结构**：

1. 场景：短剧在手机上看累，iPhone 镜像能投到 Mac，但手势靠鼠标模拟很别扭。列出 4 个具体痛点（同 V2EX）。
2. 剧控是什么、怎么装：截图，三步安装，「仍要打开」的说明。
3. 实现：CGEventTap 拦截按键；像素滚动翻页；在进度条上相对拖动来快进；长按实现 2 倍速；用 AX 读取窗口坐标，按比例换算按钮位置。附 3 个踩坑（phase 滚动、line 滚动、双击点赞）。
4. 隐私：不联网，只在镜像窗口前台时生效，开源可查。
5. 限制：只支持 Mac；欧盟用不了；未公证；快进秒数是估算值；目前只适配红果。
6. 链接：`?utm_source=sspai`

---

## B 站

**标题**：Mac 上刷红果短剧，方向键当遥控器｜iPhone 镜像 + 剧控（免费开源）

**视频**：`site/public/demo/demo.mp4`（35 秒）。可以加一段 30 秒的口播开头：痛点 → 演示 → 怎么装。

**简介**：剧控 DramaPad，免费开源的 Mac 小工具。↓ 下一集，→ 快进，按住 → 2 倍速，空格暂停，F 清屏。官网 dramapad.hidawnllc.com（?utm_source=bilibili），源码 github.com/haoliucha/dramapad。需要 macOS 15 + iOS 18。

**标签**：Mac、iPhone 镜像、红果短剧、效率工具、开源

---

## Reddit r/macapps

**Title**: I made a free, open-source keyboard remote for short-drama apps in iPhone Mirroring

iPhone Mirroring on macOS 15 is great for watching vertical short dramas (I use the Chinese app Hongguo/红果短剧), but it's built for fingers: scrolling to the next episode is flaky with a mouse, the progress bar is tiny, and 2× speed needs a long press.

DramaPad is a small menu-bar app that only kicks in while iPhone Mirroring is frontmost: ↓/↑ next/previous episode, ←/→ seek, hold → for 2×, Space to pause, F to clear the screen. Mouse side buttons switch episodes too. No network access, no keystroke logging, MIT-licensed Swift.

Fun finding: iPhone Mirroring ignores the `Ended` phase of trackpad-style scroll gestures (the page gets stuck mid-swipe), but a burst of phase-less pixel scroll events flips exactly one page.

Demo and download: https://dramapad.hidawnllc.com/en?utm_source=reddit · Source: https://github.com/haoliucha/dramapad

Not notarized yet, so you'll need "Open Anyway" once. Requires macOS 15 + iOS 18; iPhone Mirroring isn't available in the EU.

---

## Product Hunt

- **Name**: DramaPad
- **Tagline**: A keyboard remote for short-drama apps in iPhone Mirroring
- **Description**: Watch vertical short dramas from your iPhone on your Mac with iPhone Mirroring, and control them from the keyboard: next episode, seek, 2× speed, pause. Free, open source, no network, no keystroke logging.
- **Links**: https://dramapad.hidawnllc.com/en?utm_source=producthunt, GitHub
- **Media**: `site/public/og.jpg`, `docs/demo/demo.gif`, `site/public/demo/demo.mp4`
- **First comment**: why I built it (same pain points as above) + how it works + its limits.
