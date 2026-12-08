import AppKit
import ApplicationServices

/// 「iPhone 镜像」App 的查询工具。
enum Mirror {
    static let bundleID = "com.apple.ScreenContinuity"

    static var app: NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
    }

    static var isFront: Bool {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier == bundleID
    }

    /// 镜像窗口的位置与大小，全局坐标、左上角为原点（与 CGEvent 同一坐标系）。
    static func frame() -> CGRect? {
        guard let app else { return nil }
        return axFrame(pid: app.processIdentifier) ?? windowListFrame(pid: app.processIdentifier)
    }

    /// 窗口比高宽 = 横屏（视频点了「全屏观看」后，iPhone 镜像窗口会跟着转成横向）。
    static func isLandscape(_ f: CGRect) -> Bool { f.width > f.height }

    private static func axFrame(pid: pid_t) -> CGRect? {
        let axApp = AXUIElementCreateApplication(pid)
        var winRef: CFTypeRef?
        if AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &winRef) != .success {
            guard AXUIElementCopyAttributeValue(axApp, kAXMainWindowAttribute as CFString, &winRef) == .success else {
                return nil
            }
        }
        guard let winRef, CFGetTypeID(winRef) == AXUIElementGetTypeID() else { return nil }
        let win = winRef as! AXUIElement

        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(win, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(win, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let posRef, let sizeRef else { return nil }

        var origin = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(posRef as! AXValue, .cgPoint, &origin)
        AXValueGetValue(sizeRef as! AXValue, .cgSize, &size)
        guard size.width > 50, size.height > 50 else { return nil }
        return CGRect(origin: origin, size: size)
    }

    /// 备用：不需要辅助功能权限，从窗口列表里取该进程最大的普通窗口。
    private static func windowListFrame(pid: pid_t) -> CGRect? {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
                as? [[String: Any]] else { return nil }
        var best: CGRect?
        for info in list {
            guard (info[kCGWindowOwnerPID as String] as? pid_t) == pid,
                  (info[kCGWindowLayer as String] as? Int) == 0,
                  let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: boundsDict) else { continue }
            if rect.width * rect.height > (best.map { $0.width * $0.height } ?? 0) { best = rect }
        }
        return best
    }
}

/// 跟踪 iPhone 镜像是否在前台，供控制台与按键拦截使用。
final class MirrorState: ObservableObject {
    static let shared = MirrorState()

    @Published private(set) var isFront = false
    @Published private(set) var isRunning = false
    @Published private(set) var isLandscape = false

    var onFrontChange: ((Bool) -> Void)?

    /// 用最新的窗口尺寸更新横竖屏；方向变了就重置工具栏估计。
    func updateOrientation(_ frame: CGRect? = Mirror.frame()) {
        guard let frame else { return }
        let landscape = Mirror.isLandscape(frame)
        guard landscape != isLandscape else { return }
        isLandscape = landscape
        ToolbarTracker.shared.reset()
    }

    func start() {
        let nc = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didActivateApplicationNotification,
                     NSWorkspace.didLaunchApplicationNotification,
                     NSWorkspace.didTerminateApplicationNotification] {
            nc.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        }
        refresh()
    }

    func refresh() {
        isRunning = Mirror.app != nil
        let front = Mirror.isFront
        if front != isFront {
            isFront = front
            onFrontChange?(front)
        }
    }
}
