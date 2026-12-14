# 剧控 DramaPad

**在 Mac 上刷红果：iPhone 镜像 + 剧控。** 剧控（DramaPad）是一个免费开源的 macOS 菜单栏小工具：用苹果自带的「iPhone 镜像」把手机上的红果短剧投到 Mac 屏幕后，剧控把翻集、快进、倍速交给键盘。 ↓ 下一集、→ 快进、按住 → 2 倍速，不用再拿鼠标在镜像窗口里拖来拖去。不联网，不记录按键。

官网：<https://dramapad.hidawnllc.com> · 下载：[最新版本](https://github.com/haoliucha/dramapad/releases/latest) · [English](#english)

[![剧控演示：按 ↓ 左上角从第 3 集变成第 4 集；按 → / ← 进度条前进、后退一小段](docs/demo/demo.gif)](https://dramapad.hidawnllc.com/#demo)

上面是 1 分钟演示里的两段（全部是真实录屏，画面里跟着变的地方会被框出来放大）。[在官网看完整 1 分钟演示 ›](https://dramapad.hidawnllc.com/#demo)

## 键盘就是遥控器

快捷键只在 iPhone 镜像位于前台时生效，离开就还给你的键盘。切到 iPhone 镜像时，窗口上方会出现剧控的手柄，按哪个键，手柄上的哪个键就亮起。

**方向键：翻集和进度**

| 按键 | 作用 |
|---|---|
| ↓ / ↑ | 下一集 / 上一集 |
| → | 快进一小段（约一集长度的 1/8）；**按住**是 2 倍速，松开恢复 |
| ← | 后退一小段；**按住**连续后退 |
| 空格 | 暂停 / 继续 |

**功能键**

| 分组 | 按键 | 作用 |
|---|---|---|
| 画面 | C | 清屏，藏起弹幕和按钮；横屏全屏时显示 / 隐藏工具栏 |
| | F | 横屏剧进入 / 退出全屏，手柄自动分到左右两边 |
| 进出 | Enter | 在首页推荐里直接进入整部剧（等于点「观看完整短剧」） |
| | Esc | 返回上一页；横屏全屏时先退出全屏 |
| 帮助 | ? | 在手柄旁标出每个键的作用（鼠标停在按键上也会显示） |

**其他**：鼠标侧键也能翻上一集 / 下一集；在 iPhone 里打字时，按 ⌃⌥M 暂停所有快捷键，再按一次恢复。

## 安装

1. 从 [Releases](https://github.com/haoliucha/dramapad/releases/latest) 下载 `DramaPad-x.y.z.dmg`，把「剧控」拖进「应用程序」。
2. 第一次打开时，macOS 会提示「无法验证开发者」（剧控是开源软件，暂未购买 Apple 开发者证书）：
   打开「系统设置 › 隐私与安全性」，滚到底部，点「仍要打开」。
   也可以在终端执行：`xattr -dr com.apple.quarantine /Applications/DramaPad.app`
3. 按引导打开「辅助功能」开关，然后打开 iPhone 镜像，按一下 ↓。

## 系统要求

- macOS 15 或更新，Apple 芯片或带 T2 芯片的 Intel Mac
- iOS 18 或更新，并已能正常使用「iPhone 镜像」（欧盟地区暂不可用）
- 目前内置红果短剧的按钮位置；只收录没有 Mac 版的短剧 App

## 为什么需要「辅助功能」权限

剧控需要在 iPhone 镜像位于前台时截获方向键，并把它翻译成镜像窗口能识别的滚动和点击，这必须有「辅助功能」权限。剧控不联网，也不保存或上传你按了什么，源码都在这里，可以自行检查。

## 从源码构建

```bash
scripts/build-app.sh          # 生成 build/DramaPad.app
UNIVERSAL=1 scripts/build-app.sh && scripts/make-dmg.sh   # 发布用的通用版 DMG
```

> 开发期用的是 ad-hoc 签名，每次重新编译后，系统可能要求你在「辅助功能」里重新勾选剧控（先删除旧条目再添加）。

发布：推送 `v*` 标签后，GitHub Actions 会自动构建 DMG 并创建 Release。

## 目录

- `Sources/DramaPad/`：App 源码（Swift / SwiftUI）
  - `Actions.swift`：把按键翻译成 iPhone 镜像能识别的滚动、点击和拖动
  - `KeyTap.swift`：全局拦截按键和鼠标侧键
  - `Console.swift`：贴在镜像窗口旁的手柄面板（竖屏底座 / 横屏左右手柄）
  - `Settings.swift`：参数与默认值（按红果短剧实测）
- `scripts/`：打包脚本、DMG、图标生成
- `site/`：官网源码（Astro，部署到 Cloudflare，见 `.github/workflows/site.yml`）
- `iphone_mirror_video.lua`：最初的 Hammerspoon 版本，作为参考保留

## 已知限制

- 红果改版后按钮位置可能变化，需要调整 `Settings.swift` 里的比例（校准功能在后续版本提供）。
- 快进 / 后退是在进度条上按比例拖动，每次约为一集长度的 1/8（40 秒的集约 5 秒，2 分钟的集约 15 秒），不是固定秒数。

## 关于

由 [Hidawn LLC](https://hidawnllc.com) 开发，MIT 许可证。剧控与 Apple、红果短剧、字节跳动均无关联；「iPhone 镜像」是 Apple 的功能，「红果短剧」是其所有者的商标。

---

## English

**DramaPad (剧控) is a free, open-source macOS menu-bar app that turns your arrow keys into a remote for short-drama apps such as Hongguo (红果短剧) running in macOS iPhone Mirroring.** ↓ next episode, ↑ previous, →/← skip ahead or back about 1/8 of the episode, hold → for 2× speed, Space to pause, C to clear the screen, F to enter or leave fullscreen for landscape videos, Enter to open the full drama from the feed, Esc to go back. No network access, no keystroke logging. [Watch the 1-minute demo](https://dramapad.hidawnllc.com/en#demo).

Requirements: macOS 15+, iOS 18+, iPhone Mirroring (not available in the EU). Download the DMG from [Releases](https://github.com/haoliucha/dramapad/releases/latest); because the app is not notarized yet, open it once via System Settings › Privacy & Security › Open Anyway, then grant Accessibility access when asked.

MIT licensed. Made by [Hidawn LLC](https://hidawnllc.com). Not affiliated with Apple, ByteDance or Hongguo.
