import AppKit
import SwiftUI

@main
struct DramaPadApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings = Settings.shared

    var body: some Scene {
        MenuBarExtra {
            MenuContent()
                .environmentObject(settings)
        } label: {
            Image(nsImage: Glyph.menuBar())
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var watchdog: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        ConsoleController.shared.setup()

        MirrorState.shared.onFrontChange = { front in
            ConsoleController.shared.frontChanged(front)
            if !front { KeyTap.shared.reset() }
        }
        MirrorState.shared.start()
        ConsoleController.shared.frontChanged(MirrorState.shared.isFront)

        if Permissions.trusted { KeyTap.shared.start() }
        if !Permissions.trusted || !Settings.shared.onboarded {
            OnboardingController.shared.show()
        }

        // 看门狗：权限授予后自动启动监听；被系统停用时重新启用
        watchdog = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            guard Permissions.trusted else { return }
            if KeyTap.shared.start(), !KeyTap.shared.isRunning { KeyTap.shared.reenable() }
        }
    }
}

// MARK: - 菜单栏

struct MenuContent: View {
    @EnvironmentObject var settings: Settings

    var body: some View {
        if !Permissions.trusted {
            Button("需要授权「辅助功能」…") { OnboardingController.shared.show() }
            Divider()
        }
        Toggle("启用快捷键    ⌃⌥M", isOn: $settings.enabled)
        Toggle("显示控制台", isOn: $settings.showConsole)
        Picker("控制台位置", selection: $settings.dockLeft) {
            Text("镜像窗口右侧").tag(false)
            Text("镜像窗口左侧").tag(true)
        }
        Toggle("控制台里显示 ⌘ 系统快捷键", isOn: $settings.showSystemKeys)
        Divider()
        Text("当前 App：\(settings.profile.name)")
        Divider()
        Button("打开 iPhone 镜像") { Permissions.openMirroring() }
        Button("首次使用引导…") { OnboardingController.shared.show() }
        Divider()
        Button("退出剧控") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}

// MARK: - 权限与系统跳转

enum Permissions {
    static var trusted: Bool { AXIsProcessTrusted() }

    static func requestAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static func openMirroring() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: Mirror.bundleID) else { return }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
}

// MARK: - 菜单栏单色图标：四个方向箭头 + 中心圆点

enum Glyph {
    static func menuBar() -> NSImage {
        let size: CGFloat = 18
        let s = size / 16
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { _ in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            let path = NSBezierPath()
            path.lineWidth = 1.4 * s
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            let strokes: [[(CGFloat, CGFloat)]] = [
                [(6, 3.8), (8, 1.8), (10, 3.8)],
                [(6, 12.2), (8, 14.2), (10, 12.2)],
                [(3.8, 6), (1.8, 8), (3.8, 10)],
                [(12.2, 6), (14.2, 8), (12.2, 10)],
            ]
            for pts in strokes {
                path.move(to: NSPoint(x: pts[0].0 * s, y: pts[0].1 * s))
                for p in pts.dropFirst() { path.line(to: NSPoint(x: p.0 * s, y: p.1 * s)) }
            }
            path.stroke()
            NSBezierPath(ovalIn: NSRect(x: 5.4 * s, y: 5.4 * s, width: 5.2 * s, height: 5.2 * s)).fill()
            return true
        }
        image.isTemplate = true
        return image
    }
}
