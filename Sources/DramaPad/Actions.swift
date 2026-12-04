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

    private func post(_ event: CGEvent?) { event?.post(tap: .cghidEventTap) }

    private func mouse(_ type: CGEventType, at p: CGPoint) {
        post(CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: p, mouseButton: .left))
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

    // MARK: - 单击

    private func click(_ ratio: CGPoint) {
        guard let f = Mirror.frame() else { return }
        let p = point(ratio, in: f)
        let saved = Self.cursor
        moveCursor(p)
        mouse(.leftMouseDown, at: p)
        after(0.05) {
            self.mouse(.leftMouseUp, at: p)
            self.after(0.05) { self.moveCursor(saved) }
        }
    }

    func togglePlay() { click(profile.playPoint) }
    func toggleClean() { click(profile.cleanPoint) }
}
