import AppKit
import SwiftUI

/// 首次启动引导：3 步，每步一张图 + 一个按钮，检测到完成就自动进入下一步。
final class OnboardingController {
    static let shared = OnboardingController()
    private var window: NSWindow?

    func show() {
        if window == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 340),
                             styleMask: [.titled, .closable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.title = "欢迎使用剧控"
            w.titlebarAppearsTransparent = true
            w.isReleasedWhenClosed = false
            let view = OnboardingView(close: { [weak self] in self?.window?.close() })
                .environmentObject(ConsoleController.shared.model)
                .environmentObject(MirrorState.shared)
                .environmentObject(Settings.shared)
            w.contentView = NSHostingView(rootView: view)
            w.center()
            window = w
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct OnboardingView: View {
    var close: () -> Void

    @EnvironmentObject var model: ConsoleModel
    @EnvironmentObject var mirror: MirrorState
    @EnvironmentObject var settings: Settings

    @State private var trusted = Permissions.trusted
    @State private var swipesAtStart: Int?
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var step: Int {
        if !trusted { return 0 }
        if !mirror.isRunning { return 1 }
        if let start = swipesAtStart, model.swipeCount > start { return 3 }
        return 2
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack(spacing: 8) {
                ForEach(0..<3) { i in
                    Capsule()
                        .fill(i <= min(step, 2) ? Color.accentColor : Color.primary.opacity(0.15))
                        .frame(width: i == min(step, 2) ? 22 : 8, height: 8)
                }
            }
            .animation(.easeOut, value: step)
            .padding(.top, 28)

            picture
                .frame(height: 150)

            Text(title).font(.system(size: 18, weight: .semibold))

            action
                .controlSize(.large)
                .padding(.bottom, 24)
        }
        .frame(width: 460, height: 340)
        .onAppear { swipesAtStart = model.swipeCount }
        .onReceive(ticker) { _ in
            let now = Permissions.trusted
            if now && !trusted { KeyTap.shared.start() }
            trusted = now
            mirror.refresh()
        }
    }

    private var title: String {
        switch step {
        case 0: return "打开「辅助功能」开关"
        case 1: return "打开 iPhone 镜像"
        case 2: return "切到 iPhone 镜像，按一下 ↓"
        default: return "可以开始刷剧了"
        }
    }

    @ViewBuilder private var picture: some View {
        switch step {
        case 0:
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable().frame(width: 56, height: 56)
                Text("剧控").font(.system(size: 16, weight: .medium))
                Toggle("", isOn: .constant(true)).toggleStyle(.switch).labelsHidden().disabled(true)
            }
            .padding(18)
            .background(RoundedRectangle(cornerRadius: 14).fill(Color.primary.opacity(0.06)))
        case 1:
            Image(systemName: "iphone.gen3")
                .font(.system(size: 88, weight: .light))
                .foregroundStyle(Color.accentColor)
        case 2:
            HStack(spacing: 28) {
                Image(systemName: "rectangle.portrait.on.rectangle.portrait")
                    .font(.system(size: 70, weight: .light))
                Text("↓")
                    .font(.system(size: 40, weight: .semibold))
                    .frame(width: 72, height: 64)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.1)))
            }
            .foregroundStyle(Color.primary)
        default:
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 88))
                .foregroundStyle(.green)
        }
    }

    @ViewBuilder private var action: some View {
        switch step {
        case 0:
            Button("去打开") { Permissions.requestAccessibility() }
                .buttonStyle(.borderedProminent)
        case 1:
            Button("打开 iPhone 镜像") { Permissions.openMirroring() }
                .buttonStyle(.borderedProminent)
        case 2:
            Button("跳过") { finish() }
        default:
            Button("完成") { finish() }
                .buttonStyle(.borderedProminent)
        }
    }

    private func finish() {
        settings.onboarded = true
        close()
    }
}
