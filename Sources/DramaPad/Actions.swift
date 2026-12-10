import AppKit
import CoreGraphics

/// 把「下一集 / 快进 / 暂停…」翻译成 iPhone 镜像能识别的鼠标与滚动事件。
/// 逻辑逐项移植自 iphone_mirror_video.lua，参数见 AppProfile。全部在主线程运行。
final class Actions {
    static let shared = Actions()

    private var profile: AppProfile { Settings.shared.profile }

    private var swiping = false
    private var lastSwipe: TimeInterval = 0
    private var holding = false
    private var holdRestore: CGPoint?
    private var seeking = false

    // MARK: - 基础

    private static var cursor: CGPoint { CGEvent(source: nil)?.location ?? .zero }

    /// 打在自发事件上的标记，KeyTap 据此区分「我们模拟的点击」和「用户自己的点击」。
    static let marker: Int64 = 0x44_52_4D_50   // "DRMP"

    private func post(_ event: CGEvent?) {
        guard let event else { return }
        event.setIntegerValueField(.eventSourceUserData, value: Self.marker)
        event.post(tap: .cghidEventTap)
    }

    private func mouse(_ type: CGEventType, at p: CGPoint, clickState: Int64 = 1) {
        let e = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: p, mouseButton: .left)
        e?.setIntegerValueField(.mouseEventClickState, value: clickState)
        post(e)
    }

    private func moveCursor(_ p: CGPoint) { CGWarpMouseCursorPosition(p) }

    private func point(_ r: CGPoint, in f: CGRect) -> CGPoint {
        CGPoint(x: f.minX + f.width * r.x, y: f.minY + f.height * r.y)
    }

    private func after(_ s: TimeInterval, _ block: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: block)
    }

    // MARK: - 切集（dir: 1 = 下一集，-1 = 上一集）

    func swipe(_ dir: Double) {
        let now = ProcessInfo.processInfo.systemUptime
        guard !swiping, now - lastSwipe >= profile.cooldown, let f = Mirror.frame() else { return }

        // 滚动事件发给光标下的窗口，所以先把光标挪进镜像窗口，结束后再挪回来
        let cur = Self.cursor
        var restore: CGPoint?
        if !f.insetBy(dx: 1, dy: 1).contains(cur) {
            restore = cur
            moveCursor(CGPoint(x: f.midX, y: f.minY + f.height * 0.55))
        }
        swiping = true
        lastSwipe = now

        let p = profile
        let dy = Int32(p.stepPixels * p.nextDirection * dir)
        var i = 0
        func step() {
            i += 1
            post(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: dy, wheel2: 0, wheel3: 0))
            if i < p.steps {
                after(p.stepInterval, step)
            } else {
                after(0.05) {
                    if let restore { self.moveCursor(restore) }
                    self.swiping = false
                }
            }
        }
        step()
    }

    // MARK: - 长按 = 2 倍速

    func holdStart() {
        guard !holding, let f = Mirror.frame() else { return }
        let p = point(profile.holdPoint, in: f)
        holding = true
        holdRestore = Self.cursor
        moveCursor(p)
        mouse(.leftMouseDown, at: p)
    }

    func holdEnd() {
        guard holding else { return }
        holding = false
        mouse(.leftMouseUp, at: Self.cursor)
        if let r = holdRestore { moveCursor(r) }
        holdRestore = nil
    }

    // MARK: - 快进 / 后退 N 秒：在进度条上相对拖动（dir: 1 = 快进，-1 = 后退）

    func seek(_ dir: Double) {
        guard !seeking, let f = Mirror.frame() else { return }
        seeking = true
        let p = profile
        let barWidth = f.width * (p.barRight - p.barLeft)
        let dist = barWidth * p.seekSeconds / p.episodeSecs * dir
        let start = CGPoint(x: f.minX + f.width * 0.5, y: f.minY + f.height * p.barY)
        let saved = Self.cursor

        moveCursor(start)
        mouse(.leftMouseDown, at: start)
        let steps = 6
        var i = 0
        func step() {
            i += 1
            let q = CGPoint(x: start.x + dist * Double(i) / Double(steps), y: start.y)
            moveCursor(q)
            mouse(.leftMouseDragged, at: q)
            if i < steps {
                after(0.03, step)
            } else {
                after(0.12) {
                    self.mouse(.leftMouseUp, at: q)
                    self.after(0.05) {
                        self.moveCursor(saved)
                        self.seeking = false
                    }
                }
            }
        }
        after(0.12, step)
    }

    // MARK: - 单击 / 双击

    /// 把光标挪到 p 并发一个移动事件，稍等再按下。
    /// 只瞬移光标就立刻按下，iPhone 镜像还没同步到新位置，点击会落在旧位置：
    /// 画面中心/非中心这种大区域看不出来，左上角 < 这种小按钮就会点空（实测）。
    private func moveThenPress(_ p: CGPoint, _ press: @escaping () -> Void) {
        moveCursor(p)
        post(CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: p, mouseButton: .left))
        after(profile.clickSettle, press)
    }

    private func click(_ ratio: CGPoint, in f: CGRect, then done: (() -> Void)? = nil) {
        let p = point(ratio, in: f)
        let saved = Self.cursor
        let hold = profile.clickHold
        moveThenPress(p) {
            self.mouse(.leftMouseDown, at: p)
            self.after(hold) {
                self.mouse(.leftMouseUp, at: p)
                self.after(0.05) {
                    self.moveCursor(saved)
                    done?()
                }
            }
        }
    }

    /// 模拟双击：节奏接近人手（按住 ~90ms、间隔 ~150ms），第二下带 clickState = 2。
    /// 太快的节奏（40ms/80ms）实测会被 iPhone 当成两次单击。
    private func doubleClick(_ ratio: CGPoint, in f: CGRect, then done: (() -> Void)? = nil) {
        let p = point(ratio, in: f)
        let saved = Self.cursor
        let hold = profile.doubleClickHold, gap = profile.doubleClickGap
        moveThenPress(p) {
        self.mouse(.leftMouseDown, at: p, clickState: 1)
        self.after(hold) {
            self.mouse(.leftMouseUp, at: p, clickState: 1)
            self.after(gap) {
                self.mouse(.leftMouseDown, at: p, clickState: 2)
                self.after(hold) {
                    self.mouse(.leftMouseUp, at: p, clickState: 2)
                    self.after(0.05) {
                        self.moveCursor(saved)
                        done?()
                    }
                }
            }
        }
        }
    }

    /// 取镜像窗口并顺手更新横竖屏状态。
    private func currentFrame() -> CGRect? {
        guard let f = Mirror.frame() else { return nil }
        MirrorState.shared.updateOrientation(f)
        return f
    }

    // MARK: - 暂停 / 清屏 / 全屏

    private var toggling = false

    /// 竖屏：单击中部。横屏全屏按 landscapePauseMode：
    /// - double：总是双击中心（不唤出工具栏）
    /// - auto：工具栏隐藏时双击，显示时单击
    /// - show：工具栏显示时单击；隐藏时先单击唤出工具栏，稍等再单击暂停按钮
    func togglePlay() {
        guard let f = currentFrame() else { return }
        guard Mirror.isLandscape(f) else { return click(profile.playPoint, in: f) }
        guard !toggling else { return }
        let tracker = ToolbarTracker.shared
        let mode = profile.landscapePauseMode
        dpLog.notice("space: mode=\(mode, privacy: .public) visible=\(tracker.visible) hold=\(self.profile.doubleClickHold) gap=\(self.profile.doubleClickGap)")
        if mode == "double" || (mode == "auto" && !tracker.visible) {
            toggling = true
            doubleClick(profile.landscapePlayPoint, in: f) { self.toggling = false }
            tracker.togglePause(showToolbar: false)
            return
        }
        if tracker.visible {
            click(profile.landscapePlayPoint, in: f)
            tracker.togglePause()
            return
        }
        toggling = true
        tracker.show()
        click(profile.landscapePlayPoint, in: f) {
            self.after(self.profile.toolbarShowDelay) {
                defer { self.toggling = false }
                guard let f = Mirror.frame(), Mirror.isLandscape(f) else { return }
                self.click(self.profile.landscapePlayPoint, in: f)
                tracker.togglePause()
            }
        }
    }

    /// 竖屏：点右下角清屏按钮。横屏全屏：单击非中心区域，切换工具栏显示。
    func toggleClean() {
        guard let f = currentFrame() else { return }
        guard Mirror.isLandscape(f) else { return click(profile.cleanPoint, in: f) }
        click(profile.landscapeCleanPoint, in: f)
        ToolbarTracker.shared.toggleVisible()
    }

    /// 竖屏：点「全屏观看」进入横屏全屏。
    /// 横屏：不依赖工具栏估计（在它自动隐藏的边界上容易判断错），直接点左上角 <：
    /// 工具栏显示时这一下就退出；隐藏时这一下只把工具栏唤出。等一会儿若窗口仍是横屏，再点一次 <。
    func toggleFullscreen(then done: (() -> Void)? = nil) {
        guard let f = currentFrame() else { done?(); return }
        guard Mirror.isLandscape(f) else { return click(profile.fullscreenPoint, in: f, then: done) }
        ToolbarTracker.shared.show()
        click(profile.exitFullscreenPoint, in: f) {
            self.after(self.profile.exitRetryDelay) {
                // 已转回竖屏就别再点：竖屏左上角是返回剧集列表
                guard let f = Mirror.frame(), Mirror.isLandscape(f) else {
                    dpLog.notice("exit fullscreen: done in one click")
                    done?()
                    return
                }
                dpLog.notice("exit fullscreen: still landscape, clicking < again")
                self.click(self.profile.exitFullscreenPoint, in: f, then: done)
            }
        }
    }

    // MARK: - 观看完整短剧

    private var enteringDrama = false

    /// 竖屏：点首页推荐流底部的「观看完整短剧」，进入这部剧。横屏没有这个按钮，不做任何事。
    @discardableResult
    func watchFull() -> Bool {
        guard !enteringDrama, !goingBack, !swiping, !holding, !seeking, !toggling,
              let f = currentFrame(), !Mirror.isLandscape(f) else { return false }
        enteringDrama = true
        click(profile.watchFullPoint, in: f) { self.enteringDrama = false }
        return true
    }

    // MARK: - 返回

    private var goingBack = false

    /// 竖屏：点左上角 <，返回上一页。横屏全屏：只退出全屏。
    /// 整个过程（含退出全屏的补点）中忽略重复触发：连按时第二下可能落在刚转回的竖屏上，多退一层。
    /// 返回 false 表示这次没有执行。
    @discardableResult
    func goBack() -> Bool {
        guard !goingBack, !enteringDrama, !swiping, !holding, !seeking, !toggling, let f = currentFrame() else { return false }
        goingBack = true
        let done = {
            // 窗口转回竖屏有一小段动画，稍等再接受下一次
            self.after(0.4) { self.goingBack = false }
        }
        if Mirror.isLandscape(f) {
            toggleFullscreen(then: done)
        } else {
            click(profile.backPoint, in: f, then: done)
        }
        return true
    }
}
