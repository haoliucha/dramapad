import Foundation
import os

let dpLog = Logger(subsystem: "app.dramapad", category: "landscape")
import CoreGraphics

/// 横屏全屏时估计「工具栏是否显示、视频是否暂停」。
/// 读不到 iPhone 画面，只能根据我们发出的点击、用户自己的点击和自动隐藏计时来推算。
/// 估错的代价是某一次空格没生效或多唤出一次工具栏，再按一次即可回到正确状态。
/// 全部在主线程运行。
final class ToolbarTracker {
    static let shared = ToolbarTracker()

    private(set) var visible = false
    private(set) var paused = false
    private var hideWork: DispatchWorkItem?

    private var profile: AppProfile { Settings.shared.profile }

    /// 竖屏 ↔ 横屏切换时回到初始假设。
    func reset() {
        dpLog.notice("reset (orientation changed)")
        paused = false
        if profile.toolbarVisibleOnEnter { show() } else { hide() }
    }

    func show() {
        visible = true
        scheduleHide()
    }

    func hide() {
        visible = false
        hideWork?.cancel(); hideWork = nil
    }

    func toggleVisible() { visible ? hide() : show() }

    /// 点了暂停/播放按钮后工具栏仍显示，并重新开始自动隐藏计时。
    func togglePause(showToolbar: Bool = true) {
        paused.toggle()
        if showToolbar { show() }
        dpLog.notice("togglePause -> paused=\(self.paused) visible=\(self.visible)")
    }

    /// 用户自己在镜像窗口里点了一下（ratio 为窗口内比例坐标）。
    func userClicked(at ratio: CGPoint, clickState: Int64) {
        dpLog.notice("userClicked ratio=(\(ratio.x), \(ratio.y)) clickState=\(clickState) center=\(self.inCenter(ratio)) visible=\(self.visible)")
        if clickState >= 2 {
            // 双击的第一下已按单击处理过：工具栏原本隐藏时第一下把它唤出，
            // 第二下落在中心即暂停；原本显示时两下相当于暂停又恢复，状态不变。
            if inCenter(ratio), visible { togglePause() }
            return
        }
        if inCenter(ratio) {
            if visible { togglePause() } else { show() }
        } else {
            toggleVisible()
        }
    }

    func inCenter(_ r: CGPoint) -> Bool {
        abs(r.x - 0.5) <= profile.landscapeCenterRadius && abs(r.y - 0.5) <= profile.landscapeCenterRadius * 1.5
    }

    private func scheduleHide() {
        // 实测红果：不论播放还是暂停，工具栏都在显示约 4~5 秒后自动隐藏
        hideWork?.cancel(); hideWork = nil
        let w = DispatchWorkItem { [weak self] in
            self?.visible = false
            dpLog.notice("toolbar auto-hidden")
        }
        hideWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + profile.toolbarAutoHide, execute: w)
    }
}
