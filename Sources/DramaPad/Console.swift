import AppKit
import SwiftUI

enum PadKey: Hashable { case up, down, left, right, play, clean }

/// 控制台的显示状态：哪个键正按着、哪个在长按、刚按过哪个（短暂高亮）。
final class ConsoleModel: ObservableObject {
    @Published var pressed: PadKey?
    @Published var holding: PadKey?
    @Published var flash: PadKey?
    @Published var showSystem = false
    @Published var active = true
    @Published var swipeCount = 0

    var hovering = false {
        didSet { hovering ? wake() : scheduleIdle() }
    }

    private var flashWork: DispatchWorkItem?
    private var idleWork: DispatchWorkItem?

    func isLit(_ k: PadKey) -> Bool { pressed == k || holding == k || flash == k }

    /// 按下（← → 会先进入「蓄力」，0.3 秒后变长按）
    func press(_ k: PadKey) {
        pressed = k
        wake()
    }

    func hold(_ k: PadKey) { holding = k }

    func release(_ k: PadKey) {
        let wasActive = pressed == k || holding == k
        if pressed == k { pressed = nil }
        if holding == k { holding = nil }
        if wasActive { blink(k) }
    }

    /// 一次性动作：按下-松开
    func tap(_ k: PadKey) {
        pressed = k
        wake()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.pressed == k else { return }
            self.pressed = nil
            self.blink(k)
        }
    }

    func wake() {
        active = true
        scheduleIdle()
    }

    private func blink(_ k: PadKey) {
        flash = k
        flashWork?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.flash = nil }
        flashWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6, execute: w)
    }

    private func scheduleIdle() {
        idleWork?.cancel()
        let w = DispatchWorkItem { [weak self] in
            guard let self, !self.hovering, self.pressed == nil, self.holding == nil else { return }
            self.active = false
        }
        idleWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: w)
    }
}

/// 不抢焦点的浮动面板：点它也不会让 iPhone 镜像失去前台。
final class ConsolePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// 管理控制台面板：iPhone 镜像到前台时出现，贴在窗口旁边并跟随移动；离开时隐藏。
final class ConsoleController {
    static let shared = ConsoleController()

    let model = ConsoleModel()
    private var panel: ConsolePanel?
    private var host: NSHostingView<AnyView>?
    private var followTimer: Timer?

    func setup() {
        let p = ConsolePanel(contentRect: NSRect(x: 0, y: 0, width: 260, height: 300),
                             styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: true)
        p.isFloatingPanel = true
        p.level = .floating
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = true
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true
        p.isMovable = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

        let view = ConsoleView()
            .environmentObject(model)
            .environmentObject(Settings.shared)
        let h = NSHostingView(rootView: AnyView(view))
        p.contentView = h
        panel = p
        host = h
    }

    func frontChanged(_ front: Bool) {
        followTimer?.invalidate()
        followTimer = nil
        if front {
            model.wake()
            reposition()
            followTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                self?.reposition()
            }
        } else {
            panel?.orderOut(nil)
        }
    }

    func reposition() {
        guard let panel, let host else { return }
        let s = Settings.shared
        guard s.showConsole, MirrorState.shared.isFront, let f = Mirror.frame() else {
            panel.orderOut(nil)
            return
        }
        let size = host.fittingSize
        // f 是左上角原点；AppKit 窗口用左下角原点，按主屏高度换算
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let gap: CGFloat = 14
        var x = s.dockLeft ? f.minX - gap - size.width : f.maxX + gap
        var y = primaryHeight - f.maxY   // 面板底边与镜像窗口底边对齐

        let center = NSPoint(x: f.midX, y: primaryHeight - f.midY)
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? NSScreen.main {
            let vf = screen.visibleFrame
            x = min(max(x, vf.minX + 8), vf.maxX - size.width - 8)
            y = min(max(y, vf.minY + 8), vf.maxY - size.height - 8)
        }
        let frame = NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
}

// MARK: - 视图

struct VisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .hudWindow
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}

struct KeyCap: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .padding(.horizontal, 5)
            .frame(minWidth: 18, minHeight: 18)
            .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.primary.opacity(0.14)))
    }
}

struct ConsoleView: View {
    @EnvironmentObject var model: ConsoleModel
    @EnvironmentObject var settings: Settings

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Image(nsImage: Glyph.menuBar())
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 13, height: 13)
                Text("剧控").font(.system(size: 12, weight: .semibold))
                Text("· \(settings.profile.name)").font(.system(size: 12)).foregroundStyle(.secondary)
                Spacer()
                Toggle("", isOn: $settings.enabled)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                    .help("开关快捷键（⌃⌥M）")
            }

            PadView()
                .opacity(settings.enabled ? 1 : 0.35)
                .allowsHitTesting(settings.enabled)

            HStack(spacing: 6) {
                Button { Remote.perform(.clean) } label: {
                    HStack(spacing: 5) {
                        KeyCap(text: "F")
                        Text("清屏").font(.system(size: 12))
                    }
                    .foregroundStyle(model.isLit(.clean) ? Color.primary : Color.secondary)
                }
                .buttonStyle(.plain)

                Spacer()

                if settings.showSystemKeys {
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) { model.showSystem.toggle() }
                    } label: {
                        Text("⌘")
                            .font(.system(size: 13))
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(Color.primary.opacity(model.showSystem ? 0.2 : 0.07)))
                    }
                    .buttonStyle(.plain)
                    .help("iPhone 镜像自带快捷键")
                }
            }

            if settings.showSystemKeys && model.showSystem {
                SystemKeysView()
                    .padding(.top, 4)
            }
        }
        .padding(EdgeInsets(top: 10, leading: 12, bottom: 12, trailing: 12))
        .frame(width: 260)
        .background(VisualEffectBackground())
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
        .opacity(model.active ? 1 : 0.6)
        .animation(.easeOut(duration: 0.2), value: model.active)
        .onHover { model.hovering = $0 }
    }
}

/// 遥控器圆盘：方向键标注像说明书一样写在旁边，按下时下沉并点亮。
struct PadView: View {
    @EnvironmentObject var model: ConsoleModel

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.primary.opacity(0.07))
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5))
                .frame(width: 140, height: 140)

            arrow(.up, "chevron.up").offset(y: -48)
            arrow(.down, "chevron.down").offset(y: 48)
            arrow(.left, "chevron.left").offset(x: -48)
            arrow(.right, "chevron.right").offset(x: 48)
            centerButton

            caption("上一集", lit: model.isLit(.up)).offset(y: -84)
            caption("下一集", lit: model.isLit(.down)).offset(y: 84)
            sideCaption(model.holding == .left ? "连退中" : "后退 5s", "按住连退", lit: model.isLit(.left))
                .frame(width: 46, alignment: .trailing)
                .offset(x: -95)
            sideCaption(model.holding == .right ? "2× 播放" : "快进 5s", "按住 2×", lit: model.isLit(.right))
                .frame(width: 46, alignment: .leading)
                .offset(x: 95)
        }
        .frame(width: 236, height: 192)
    }

    private func arrow(_ k: PadKey, _ symbol: String) -> some View {
        let down = model.pressed == k || model.holding == k
        let charging = (k == .left || k == .right) && (model.pressed == k || model.holding == k)
        return Button { Remote.perform(k) } label: {
            ZStack {
                Circle().fill(Color.primary.opacity(down ? 0.24 : 0.001))
                if k == .left || k == .right {
                    Circle()
                        .trim(from: 0, to: charging ? 1 : 0)
                        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(1)
                        .animation(charging ? .linear(duration: Settings.shared.longPress) : nil, value: charging)
                }
                Image(systemName: symbol).font(.system(size: 14, weight: .bold))
            }
            .frame(width: 40, height: 40)
            .scaleEffect(down ? 0.9 : 1)
            .animation(.easeOut(duration: 0.08), value: down)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private var centerButton: some View {
        let down = model.pressed == .play
        return Button { Remote.perform(.play) } label: {
            VStack(spacing: 1) {
                Image(systemName: "playpause.fill").font(.system(size: 14))
                Text("space").font(.system(size: 9)).foregroundStyle(.secondary)
            }
            .frame(width: 48, height: 48)
            .background(Circle().fill(Color.primary.opacity(down ? 0.26 : 0.1)))
            .shadow(color: .black.opacity(down ? 0 : 0.2), radius: 1, y: 1)
            .scaleEffect(down ? 0.92 : 1)
            .animation(.easeOut(duration: 0.08), value: down)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private func caption(_ text: String, lit: Bool) -> some View {
        Text(text)
            .font(.system(size: 12, weight: lit ? .bold : .regular))
            .foregroundStyle(lit ? Color.primary : Color.secondary)
    }

    private func sideCaption(_ title: String, _ sub: String, lit: Bool) -> some View {
        VStack(spacing: 1) {
            Text(title).font(.system(size: 11.5, weight: lit ? .bold : .regular))
                .foregroundStyle(lit ? Color.primary : Color.secondary)
            Text(sub).font(.system(size: 9.5)).foregroundStyle(.tertiary)
        }
        .fixedSize()
    }
}

struct SystemKeysView: View {
    private let rows: [(String, String)] = [
        ("⌘1", "主屏幕"), ("⌘2", "App 切换器"),
        ("⌘3", "搜索"), ("⌘4", "控制中心"),
        ("⌘+ −", "窗口大小"), ("⇧ 滚动", "左右滑动"),
    ]

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
                  spacing: 6) {
            ForEach(rows, id: \.0) { row in
                HStack(spacing: 6) {
                    KeyCap(text: row.0)
                    Text(row.1).font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
        }
    }
}
