import AppKit
import SwiftUI

enum PadKey: Hashable { case up, down, left, right, play, clean, fullscreen, back }

/// 有说明引线的东西：八颗键，加上中心开关、⌘ 和 ?。
enum CalloutID: Hashable {
    case key(PadKey), hub, cmd, help

    /// 标签文字与键帽
    func text(landscape: Bool) -> (String, String) {
        switch self {
        case .key(.up): ("上一集", "↑")
        case .key(.down): ("下一集", "↓")
        case .key(.back): (landscape ? "退出全屏" : "返回", "Esc")
        case .key(.left): ("后退 · 按住连退", "←")
        case .key(.right): ("快进 · 按住 2×", "→")
        case .key(.play): ("暂停 / 播放", "space")
        case .key(.fullscreen): (landscape ? "退出全屏" : "全屏", "F")
        case .key(.clean): (landscape ? "显示 / 隐藏工具栏" : "清屏", "C")
        case .hub: ("快捷键开关", "⌃⌥M")
        case .cmd: ("镜像快捷键", "⌘")
        case .help: ("按键说明", "?")
        }
    }
}

/// 手柄的显示状态：哪个键正按着、哪个在长按、刚按过哪个（短暂高亮），以及闲置淡出。
final class ConsoleModel: ObservableObject {
    @Published var pressed: PadKey?
    @Published var holding: PadKey?
    @Published var flash: PadKey?
    @Published var showSystem = false { didSet { keepAlive() } }
    @Published var showHelp = false { didSet { keepAlive() } }

    /// 打开 / 关闭按键说明（? 按钮和键盘上的 ? 共用）。
    func toggleHelp() {
        wake()
        showHelp.toggle()
        ConsoleController.shared.reposition()
    }
    @Published var active = true
    @Published var paused = false
    @Published var swipeCount = 0

    /// 鼠标停在哪颗键上（停够 0.4 秒才设置）：非 nil 时显示全部引线，这一条高亮
    @Published var hoverKey: CalloutID?

    var hovering = false {
        didSet { hovering ? wake() : scheduleIdle() }
    }

    private var flashWork: DispatchWorkItem?
    private var idleWork: DispatchWorkItem?
    private var hoverWork: DispatchWorkItem?
    private var hoverTarget: CalloutID?

    /// 键上的 onHover 回调。从一颗键移到另一颗时（引线已显示）立即切换，不再等待。
    func hover(_ id: CalloutID, _ inside: Bool) {
        if inside {
            hoverTarget = id
            hoverWork?.cancel()
            if hoverKey != nil { hoverKey = id; return }
            let w = DispatchWorkItem { [weak self] in self?.hoverKey = id }
            hoverWork = w
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: w)
        } else {
            guard hoverTarget == id else { return }   // 已经进了别的键
            hoverTarget = nil
            hoverWork?.cancel()
            let w = DispatchWorkItem { [weak self] in self?.hoverKey = nil }
            hoverWork = w
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: w)
        }
    }

    /// 按下或刚按过：闲置时只有这颗键亮起
    func isHot(_ k: PadKey) -> Bool { pressed == k || holding == k || flash == k }

    /// 按下（← → 会先进入「蓄力」，0.3 秒后变长按）。按键不唤醒手柄，只重新计时。
    func press(_ k: PadKey) {
        pressed = k
        keepAlive()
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
        keepAlive()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.pressed == k else { return }
            self.pressed = nil
            self.blink(k)
        }
    }

    /// 鼠标移到窗口或手柄上：立刻完整显示
    func wake() {
        if !active { active = true }
        scheduleIdle()
    }

    private func keepAlive() { if active { scheduleIdle() } }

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
            guard let self else { return }
            if self.hovering || self.pressed != nil || self.holding != nil || self.showHelp || self.showSystem || self.hoverKey != nil {
                self.scheduleIdle()
                return
            }
            self.active = false
        }
        idleWork = w
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.idleDelay, execute: w)
    }

    static let idleDelay: TimeInterval = 4
}

// MARK: - 面板与布局

/// 不抢焦点的浮动面板：点它也不会让 iPhone 镜像失去前台。
final class ConsolePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    static func make() -> ConsolePanel {
        let p = ConsolePanel(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100),
                             styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: true)
        p.isFloatingPanel = true
        p.level = .floating
        p.backgroundColor = .clear
        p.isOpaque = false
        p.hasShadow = false
        p.hidesOnDeactivate = false
        p.becomesKeyOnlyIfNeeded = true
        p.isMovable = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        return p
    }
}

/// 手柄贴在镜像窗口的哪一边。
enum HandleSide { case bottom, top, left, right }

/// 一只手柄面板的几何：面板大小、镜像窗口（可见部分）在面板里的位置、窗口圆角。坐标左上角为原点。
final class HandleGeometry: ObservableObject {
    @Published var side: HandleSide = .bottom
    @Published var size: CGSize = .zero
    @Published var window: CGRect = .zero
    @Published var radius: CGFloat = 40

    func set(side: HandleSide, size: CGSize, window: CGRect, radius: CGFloat) {
        if self.side != side { self.side = side }
        if self.size != size { self.size = size }
        if self.window != window { self.window = window }
        if self.radius != radius { self.radius = radius }
    }
}

enum HandleMetrics {
    static let gap: CGFloat = 1.5            // 手柄与窗口之间的细缝
    static let portraitBody: CGFloat = 104   // 竖屏底座在窗口外的高度
    static let landscapeBody: CGFloat = 118  // 横屏手柄在窗口外的宽度
    static let portraitCell: CGFloat = 28
    static let landscapeCell: CGFloat = 32

    /// iPhone 镜像的窗口框比可见画面大：顶部 38pt 是隐藏标题栏，其余三边各 8pt 透明边（实测）。
    static func visible(_ f: CGRect) -> CGRect {
        CGRect(x: f.minX + 8, y: f.minY + 38, width: f.width - 16, height: f.height - 46)
    }

    /// 画面圆角约为短边的 15.5%（实测横屏 309pt 高 → 48pt）
    static func radius(_ v: CGRect) -> CGFloat { (min(v.width, v.height) * 0.155).rounded() }
}

/// 一只手柄里各组按键的位置（面板局部坐标，左上角原点）。按键视图和说明引线都按这里算，保证线头对准键。
struct HandleLayout {
    let side: HandleSide, size: CGSize, radius: CGFloat

    var landscape: Bool { side == .left || side == .right }
    var b: CGFloat { landscape ? HandleMetrics.landscapeCell : HandleMetrics.portraitCell }
    var spaceWidth: CGFloat { (b * 1.75).rounded() }

    /// 手柄在窗口外的部分（放按键的地方）
    var area: CGRect {
        let s = size, k = radius + HandleMetrics.gap
        switch side {
        case .bottom: return CGRect(x: 0, y: k, width: s.width, height: s.height - k)
        case .top: return CGRect(x: 0, y: 0, width: s.width, height: s.height - k)
        case .left: return CGRect(x: 0, y: 0, width: s.width - k, height: s.height)
        case .right: return CGRect(x: k, y: 0, width: s.width - k, height: s.height)
        }
    }

    /// 十字键左上角
    var dpad: CGPoint? {
        let a = area
        switch side {
        case .left: return CGPoint(x: (a.minX + (a.width - 3 * b) / 2).rounded(), y: (a.minY + (a.height - 3 * b) / 2).rounded())
        case .bottom: return CGPoint(x: a.minX + 16, y: a.minY + 9)
        case .top: return CGPoint(x: a.minX + 16, y: a.minY + 11)
        case .right: return nil
        }
    }

    /// 四键左上角
    var face: CGPoint? {
        let a = area
        switch side {
        case .right: return CGPoint(x: (a.minX + (a.width - 3 * b) / 2).rounded(), y: (a.minY + (a.height - 3 * b) / 2).rounded())
        case .bottom, .top: return CGPoint(x: a.maxX - 16 - 3 * b, y: dpad!.y)
        case .left: return nil
        }
    }

    /// ? 按钮中心：四键围出的中心格，和十字键中心的开关左右对称
    var help: CGPoint? {
        guard let f = face else { return nil }
        return CGPoint(x: f.x + 1.5 * b, y: f.y + 1.5 * b)
    }

    /// 每颗键引线的起点与走向（局部坐标）。线从键的边缘出发，沿「车道」水平走到手柄外沿。
    /// 车道彼此错开一格左右；→ 和 C 先往上绕到键组上方，两个中心键（开关、?）从键后往下穿到键组下方再出去。
    func anchors(showCmd: Bool) -> [CalloutAnchor] {
        var out: [CalloutAnchor] = []
        let up: CGFloat = landscape ? 0.6 : 0.25
        let below: (CGFloat) -> CGFloat = { y in side == .top ? y + 3 * b + 5 : y + 3.55 * b }
        if let d = dpad {
            out += [
                CalloutAnchor(id: .key(.right), start: CGPoint(x: d.x + 2.5 * b, y: d.y + b), lane: d.y - up * b),
                // 返回键占着左上角，↑ 的线从它下方出去
                CalloutAnchor(id: .key(.back), start: CGPoint(x: d.x, y: d.y + 0.35 * b), lane: d.y + 0.35 * b),
                CalloutAnchor(id: .key(.up), start: CGPoint(x: d.x + b, y: d.y + 0.85 * b), lane: d.y + 0.85 * b),
                CalloutAnchor(id: .key(.left), start: CGPoint(x: d.x, y: d.y + 1.5 * b), lane: d.y + 1.5 * b),
                CalloutAnchor(id: .key(.down), start: CGPoint(x: d.x + b, y: d.y + 2.5 * b), lane: d.y + 2.5 * b),
                CalloutAnchor(id: .hub, start: CGPoint(x: d.x + 1.5 * b, y: d.y + 1.5 * b), lane: below(d.y)),
            ]
        }
        if let f = face {
            out += [
                CalloutAnchor(id: .key(.clean), start: CGPoint(x: f.x + 0.5 * b, y: f.y + b), lane: f.y - up * b, right: true),
                CalloutAnchor(id: .key(.fullscreen), start: CGPoint(x: f.x + 2 * b, y: f.y + 0.5 * b), lane: f.y + 0.5 * b, right: true),
                CalloutAnchor(id: .key(.play), start: CGPoint(x: f.x + 1.5 * b + spaceWidth / 2, y: f.y + 2.5 * b), lane: f.y + 2.5 * b, right: true),
            ]
            if showCmd {
                out.append(CalloutAnchor(id: .cmd, start: CGPoint(x: f.x + 3 * b, y: f.y + 1.5 * b), lane: f.y + 1.5 * b, right: true))
            }
            if let h = help {
                out.append(CalloutAnchor(id: .help, start: h, lane: below(f.y), right: true))
            }
        }
        return out
    }
}

struct CalloutAnchor {
    let id: CalloutID
    var start: CGPoint
    var via: [CGPoint] = []
    var lane: CGFloat
    var right = false   // 属于右边那组（四键）

    func moved(by o: CGPoint) -> CalloutAnchor {
        var a = self
        a.start = CGPoint(x: start.x + o.x, y: start.y + o.y)
        a.via = via.map { CGPoint(x: $0.x + o.x, y: $0.y + o.y) }
        a.lane += o.y
        return a
    }
}

/// 一条说明：折线（全局坐标）+ 线端的标签。
struct Callout: Identifiable, Equatable {
    let id: CalloutID
    let points: [CGPoint]
    let end: CGPoint            // 标签贴线那一端的中点
    let extendsRight: Bool      // 标签从 end 往右展开（否则往左）
    let right: Bool
    let text: String, key: String
}

/// 把一侧的引线排开：标签竖向至少隔 27pt，不出屏幕；这一侧放不下就整组排到设备下方。
enum CalloutRouter {
    static let spacing: CGFloat = 27

    static func route(_ anchors: [CalloutAnchor], edge: CGFloat, dir: CGFloat, screen: CGRect,
                      landscape: Bool, below: inout CGFloat) -> [Callout] {
        guard !anchors.isEmpty else { return [] }
        let sorted = anchors.sorted { $0.lane < $1.lane }
        let texts = sorted.map { $0.id.text(landscape: landscape) }
        let width = texts.map(labelWidth).max() ?? 0
        let room = dir < 0 ? edge - screen.minX : screen.maxX - edge
        var out: [Callout] = []

        if room >= 16 + width + 4 {
            let ys = spread(sorted.map(\.lane), lo: screen.minY + 14, hi: screen.maxY - 14)
            for (i, a) in sorted.enumerated() {
                let y = ys[i]
                var pts = lead(a)
                pts.append(CGPoint(x: edge + dir * 6, y: a.lane))
                if abs(y - a.lane) > 0.5 { pts.append(CGPoint(x: edge + dir * 6, y: y)) }
                let end = CGPoint(x: edge + dir * 16, y: y)
                pts.append(end)
                out.append(Callout(id: a.id, points: pts, end: end, extendsRight: dir > 0, right: a.right,
                                   text: texts[i].0, key: texts[i].1))
            }
        } else {
            // 贴着屏幕边：线沿手柄外沿往下走，标签排在设备下方。最上面的车道走最外侧、落到最下面，线不交叉。
            let n = sorted.count, inward = -dir
            for (i, a) in sorted.enumerated() {
                let x = edge + inward * (3 + 4 * CGFloat(i))
                let y = below + spacing * CGFloat(n - 1 - i)
                var pts = lead(a)
                pts.append(CGPoint(x: x, y: a.lane))
                pts.append(CGPoint(x: x, y: y))
                let end = CGPoint(x: edge + inward * (3 + 4 * CGFloat(n) + 8), y: y)
                pts.append(end)
                out.append(Callout(id: a.id, points: pts, end: end, extendsRight: inward > 0, right: a.right,
                                   text: texts[i].0, key: texts[i].1))
            }
            below += spacing * CGFloat(n)
        }
        return out
    }

    /// 键 → 经过点 → 竖直走到车道
    private static func lead(_ a: CalloutAnchor) -> [CGPoint] {
        var pts = [a.start] + a.via
        if let l = pts.last, abs(l.y - a.lane) > 0.5 { pts.append(CGPoint(x: l.x, y: a.lane)) }
        return pts
    }

    /// 尽量贴着原车道放，挤的地方往两边撑开
    static func spread(_ ys: [CGFloat], lo: CGFloat, hi: CGFloat) -> [CGFloat] {
        var r = ys
        for i in r.indices where i > 0 { r[i] = max(r[i], r[i - 1] + spacing) }
        let shift = zip(r, ys).map { $0 - $1 }.reduce(0, +) / CGFloat(max(1, r.count)) / 2
        r = r.map { $0 - shift }
        for i in r.indices { r[i] = max(r[i], i > 0 ? r[i - 1] + spacing : lo) }
        if let last = r.indices.last, r[last] > hi {
            r[last] = hi
            for i in stride(from: last - 1, through: 0, by: -1) { r[i] = min(r[i], r[i + 1] - spacing) }
        }
        return r
    }

    /// 估算标签宽度（只用来判断这一侧放不放得下）
    static func labelWidth(_ t: (String, String)) -> CGFloat {
        func w(_ s: String, _ wide: CGFloat, _ narrow: CGFloat) -> CGFloat {
            s.unicodeScalars.reduce(0) { $0 + ($1.value >= 0x2E80 ? wide : narrow) }
        }
        return w(t.0, 12.5, 6.5) + max(18, w(t.1, 10.5, 7) + 8) + 22
    }
}

/// 引线面板要画的东西（全局坐标）。
final class CalloutState: ObservableObject {
    @Published var items: [Callout] = []
    @Published var card: CGRect?
    @Published var cardLine: [CGPoint] = []
    @Published var frame: CGRect = .zero

    func set(items: [Callout], card: CGRect?, cardLine: [CGPoint], frame: CGRect) {
        if self.items != items { self.items = items }
        if self.card != card { self.card = card }
        if self.cardLine != cardLine { self.cardLine = cardLine }
        if self.frame != frame { self.frame = frame }
    }
}

/// 管理手柄：iPhone 镜像到前台时出现，贴在窗口旁边并跟随移动；离开时隐藏。
/// 竖屏一块底座（放不下就换到上方），横屏左右两只手柄。
/// 另有一块铺满屏幕、透明且不接鼠标的引线面板，放在手柄下层：按 ? 或悬停按键时，
/// 从每颗键拉线到手柄外侧写说明，⌘ 列表也放在外侧，都不盖住 iPhone 画面。
final class ConsoleController {
    static let shared = ConsoleController()

    let model = ConsoleModel()
    private let geoA = HandleGeometry()   // 竖屏底座 / 横屏左手柄
    private let geoB = HandleGeometry()   // 横屏右手柄
    private let calloutState = CalloutState()
    private var panelA: ConsolePanel?
    private var panelB: ConsolePanel?
    private var calloutPanel: ConsolePanel?
    private var followTimer: Timer?
    private var mouseMonitor: Any?

    func setup() {
        panelA = makeHandle(geoA)
        panelB = makeHandle(geoB)

        let c = ConsolePanel.make()
        c.ignoresMouseEvents = true
        c.contentView = NSHostingView(rootView: AnyView(
            CalloutView()
                .environmentObject(model)
                .environmentObject(calloutState)))
        calloutPanel = c
    }

    private func makeHandle(_ geo: HandleGeometry) -> ConsolePanel {
        let p = ConsolePanel.make()
        let view = HandleView()
            .environmentObject(model)
            .environmentObject(geo)
            .environmentObject(Settings.shared)
            .environmentObject(MirrorState.shared)
        p.contentView = NSHostingView(rootView: AnyView(view))
        return p
    }

    func frontChanged(_ front: Bool) {
        followTimer?.invalidate()
        followTimer = nil
        if let m = mouseMonitor { NSEvent.removeMonitor(m); mouseMonitor = nil }
        if front {
            model.wake()
            MirrorState.shared.updateOrientation()
            reposition()
            followTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                MirrorState.shared.updateOrientation()
                self?.reposition()
            }
            // 鼠标在镜像窗口上移动 → 手柄立刻回来（自己面板上的悬停由 onHover 处理）
            mouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
                guard let self, !self.model.active, let f = Mirror.frame() else { return }
                let p = CGEvent(source: nil)?.location ?? .zero
                if f.insetBy(dx: -40, dy: -40).contains(p) { self.model.wake() }
            }
        } else {
            hideAll()
        }
    }

    private func hideAll() {
        panelA?.orderOut(nil); panelB?.orderOut(nil); calloutPanel?.orderOut(nil)
    }

    func reposition() {
        guard let panelA, let panelB, let calloutPanel else { return }
        guard Settings.shared.showConsole, MirrorState.shared.isFront, let f = Mirror.frame() else {
            hideAll()
            return
        }
        let v = HandleMetrics.visible(f)
        let r = HandleMetrics.radius(v)
        let g = HandleMetrics.gap
        let screen = screenFor(v)
        var placed: [(HandleLayout, CGRect)] = []

        if Mirror.isLandscape(f) {
            let w = r + g + HandleMetrics.landscapeBody
            let left = CGRect(x: v.minX + r - w, y: v.minY, width: w, height: v.height)
            let right = CGRect(x: v.maxX - r, y: v.minY, width: w, height: v.height)
            placed.append(place(panelA, geoA, .left, left, v, r))
            placed.append(place(panelB, geoB, .right, right, v, r))
        } else {
            let h = r + g + HandleMetrics.portraitBody
            let below = CGRect(x: v.minX, y: v.maxY - r, width: v.width, height: h)
            if below.maxY <= screen.maxY - 4 {
                placed.append(place(panelA, geoA, .bottom, below, v, r))
            } else {
                let above = CGRect(x: v.minX, y: v.minY + r - h, width: v.width, height: h)
                placed.append(place(panelA, geoA, .top, above, v, r))
            }
            panelB.orderOut(nil)
        }

        guard screen != .infinite else { calloutPanel.orderOut(nil); return }
        updateCallouts(placed, v: v, screen: screen)
        setFrame(calloutPanel, screen, show: false)
        // 放在手柄下层：线从键的后面伸出来
        if !calloutPanel.isVisible { calloutPanel.order(.below, relativeTo: panelA.windowNumber) }
    }

    private func updateCallouts(_ handles: [(HandleLayout, CGRect)], v: CGRect, screen: CGRect) {
        let landscape = handles.first?.0.landscape ?? false
        var left: [CalloutAnchor] = [], right: [CalloutAnchor] = []
        var leftEdge = v.minX, rightEdge = v.maxX, bottom = v.maxY + 4
        for (lay, rect) in handles {
            let a = lay.anchors(showCmd: Settings.shared.showSystemKeys).map { $0.moved(by: rect.origin) }
            left += a.filter { !$0.right }
            right += a.filter { $0.right }
            switch lay.side {
            case .left: leftEdge = rect.minX
            case .right: rightEdge = rect.maxX
            case .bottom: leftEdge = rect.minX; rightEdge = rect.maxX; bottom = rect.maxY + 8
            case .top: leftEdge = rect.minX; rightEdge = rect.maxX
            }
        }
        var below = bottom + 14
        var items = CalloutRouter.route(left, edge: leftEdge, dir: -1, screen: screen, landscape: landscape, below: &below)
        items += CalloutRouter.route(right, edge: rightEdge, dir: 1, screen: screen, landscape: landscape, below: &below)

        // ⌘ 列表：放在右侧外面，一根线连到 ⌘ 键
        var card: CGRect?
        var line: [CGPoint] = []
        if let cmd = right.first(where: { $0.id == .cmd }) {
            let size = SystemKeysCard.size
            if screen.maxX - rightEdge >= 16 + size.width + 4 {
                let y = min(max(cmd.lane - 40, screen.minY + 8), screen.maxY - size.height - 8)
                let c = CGRect(x: rightEdge + 16, y: y, width: size.width, height: size.height)
                let yc = min(max(cmd.lane, c.minY + 16), c.maxY - 16)
                line = [cmd.start, CGPoint(x: rightEdge + 6, y: cmd.lane), CGPoint(x: rightEdge + 6, y: yc), CGPoint(x: c.minX, y: yc)]
                card = c
            } else {
                card = CGRect(x: rightEdge - size.width, y: min(below, screen.maxY - size.height - 8),
                              width: size.width, height: size.height)
            }
        }
        calloutState.set(items: items, card: card, cardLine: line, frame: screen)
    }

    private func place(_ panel: ConsolePanel, _ geo: HandleGeometry, _ side: HandleSide,
                       _ rect: CGRect, _ v: CGRect, _ r: CGFloat) -> (HandleLayout, CGRect) {
        let win = CGRect(x: v.minX - rect.minX, y: v.minY - rect.minY, width: v.width, height: v.height)
        geo.set(side: side, size: rect.size, window: win, radius: r)
        setFrame(panel, rect)
        return (HandleLayout(side: side, size: rect.size, radius: r), rect)
    }

    /// rect 为左上角原点的全局坐标；AppKit 窗口用左下角原点，按主屏高度换算
    private func setFrame(_ panel: ConsolePanel, _ rect: CGRect, show: Bool = true) {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let frame = NSRect(x: rect.minX.rounded(), y: (primaryHeight - rect.maxY).rounded(),
                           width: rect.width.rounded(), height: rect.height.rounded())
        if panel.frame != frame { panel.setFrame(frame, display: true) }
        if show, !panel.isVisible { panel.orderFrontRegardless() }
    }

    /// 镜像窗口所在屏幕的可用区域（左上角原点，去掉了程序坞和菜单栏）
    private func screenFor(_ v: CGRect) -> CGRect {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let center = NSPoint(x: v.midX, y: primaryHeight - v.midY)
        let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) ?? NSScreen.main
        guard let vf = screen?.visibleFrame else { return .infinite }
        return CGRect(x: vf.minX, y: primaryHeight - vf.maxY, width: vf.width, height: vf.height)
    }
}

// MARK: - 配色（v6 设计稿）

struct PadTheme {
    var shellOn: Color, edge: Color, ink: Color, sub: Color
    var cross: Color, crossInk: Color, crossDown: Color
    var key: Color, keyInk: Color, keyDown: Color, keyEdge: Color, edgeWidth: CGFloat, keyChip: Color
    var space = Color(hex: 0x2FBF9A), spaceInk = Color(hex: 0x04291F)
    var charge: Color, switchOff: Color, small: Color
    var pop: Color, popInk: Color, capPop: Color, popEdge: Color

    static let dark = PadTheme(
        shellOn: .black.opacity(0.18), edge: .white.opacity(0.22),
        ink: Color(hex: 0xF4EFEA), sub: Color(hex: 0xB5ADA6),
        cross: Color(hex: 0xFF8357), crossInk: Color(hex: 0x2A1206), crossDown: Color(hex: 0xE2693E),
        key: Color(red: 62/255, green: 60/255, blue: 58/255, opacity: 0.94), keyInk: Color(hex: 0xF4EFEA),
        keyDown: Color(hex: 0x57534F), keyEdge: .white.opacity(0.18), edgeWidth: 0.5, keyChip: Color(hex: 0x5A5550),
        charge: Color(hex: 0x9FE3CF), switchOff: .black.opacity(0.45), small: .white.opacity(0.12),
        pop: Color(red: 40/255, green: 37/255, blue: 35/255, opacity: 0.96), popInk: Color(hex: 0xF4EFEA),
        capPop: Color(hex: 0x4A4642), popEdge: .white.opacity(0.14))

    static let light = PadTheme(
        shellOn: .white.opacity(0.16), edge: .white.opacity(0.55),
        ink: Color(hex: 0x2A2522), sub: Color(hex: 0x6B625C),
        cross: Color(hex: 0xFF8357), crossInk: Color(hex: 0x2A1206), crossDown: Color(hex: 0xE2693E),
        key: .white.opacity(0.94), keyInk: Color(hex: 0x2A2522), keyDown: Color(hex: 0xE2DACF),
        keyEdge: .black.opacity(0.16), edgeWidth: 1, keyChip: Color(hex: 0xE4DED6),
        charge: Color(hex: 0xBDEEDF), switchOff: Color(red: 110/255, green: 110/255, blue: 116/255, opacity: 0.85), small: .black.opacity(0.06),
        pop: Color(red: 1, green: 253/255, blue: 250/255, opacity: 0.98), popInk: Color(hex: 0x2A2522),
        capPop: Color(hex: 0xECE7E0), popEdge: .black.opacity(0.10))

    static func of(_ scheme: ColorScheme) -> PadTheme { scheme == .dark ? .dark : .light }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

// MARK: - 手柄外形

/// 手柄外壳：外侧两角跟窗口一样圆，贴窗口的一侧在窗口圆角处长出补角，内边沿窗口圆角走、留一道细缝。
struct HandleShape: Shape {
    var side: HandleSide
    var window: CGRect
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = radius, g = HandleMetrics.gap
        let radii: RectangleCornerRadii
        switch side {
        case .bottom: radii = .init(topLeading: 0, bottomLeading: r, bottomTrailing: r, topTrailing: 0)
        case .top: radii = .init(topLeading: r, bottomLeading: 0, bottomTrailing: 0, topTrailing: r)
        case .left: radii = .init(topLeading: r, bottomLeading: r, bottomTrailing: 0, topTrailing: 0)
        case .right: radii = .init(topLeading: 0, bottomLeading: 0, bottomTrailing: r, topTrailing: r)
        }
        let outer = UnevenRoundedRectangle(cornerRadii: radii, style: .circular).path(in: rect)
        let hole = RoundedRectangle(cornerRadius: r + g, style: .circular).path(in: window.insetBy(dx: -g, dy: -g))
        return outer.subtracting(hole)
    }
}

struct HandleView: View {
    @EnvironmentObject var model: ConsoleModel
    @EnvironmentObject var geo: HandleGeometry
    @EnvironmentObject var settings: Settings
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = PadTheme.of(scheme)
        let shape = HandleShape(side: geo.side, window: geo.window, radius: geo.radius)
        let lay = HandleLayout(side: geo.side, size: geo.size, radius: geo.radius)
        let idle = !model.active
        ZStack(alignment: .topLeading) {
            shape.fill(t.shellOn)
                .overlay(shape.stroke(t.edge, lineWidth: 0.5))
                .opacity(idle ? 0 : 1)
            if let d = lay.dpad { DPad(b: lay.b).offset(x: d.x, y: d.y) }
            if let f = lay.face { FaceButtons(b: lay.b).offset(x: f.x, y: f.y) }
            if let h = lay.help { HelpButton().offset(x: h.x - HelpButton.size / 2, y: h.y - HelpButton.size / 2) }
        }
        .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        .contentShape(shape)
        .animation(idle ? .easeOut(duration: 0.5) : .easeIn(duration: 0.15), value: idle)
        .onHover { model.hovering = $0 }
        .environment(\.padTheme, t)
    }
}

private struct PadThemeKey: EnvironmentKey { static let defaultValue = PadTheme.dark }
extension EnvironmentValues {
    var padTheme: PadTheme {
        get { self[PadThemeKey.self] }
        set { self[PadThemeKey.self] = newValue }
    }
}

// MARK: - 按键

/// 按下立刻反馈、松开才执行；← → 走与键盘相同的长按逻辑（按住 → 2 倍速、按住 ← 连退）。
struct PressGesture: ViewModifier {
    let key: PadKey
    @State private var down = false

    func body(content: Content) -> some View {
        content.gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !down else { return }
                    down = true
                    switch key {
                    case .right: KeyTap.shared.handleRight(down: true, isRepeat: false)
                    case .left: KeyTap.shared.handleLeft(down: true, isRepeat: false)
                    default: ConsoleController.shared.model.press(key)
                    }
                }
                .onEnded { _ in
                    down = false
                    switch key {
                    case .right: KeyTap.shared.handleRight(down: false, isRepeat: false)
                    case .left: KeyTap.shared.handleLeft(down: false, isRepeat: false)
                    default: Remote.perform(key)
                    }
                })
    }
}

extension View {
    func pad(_ key: PadKey) -> some View { modifier(PressGesture(key: key)) }
}

/// 左侧珊瑚色十字键，中心小圆点是快捷键开关。
struct DPad: View {
    let b: CGFloat
    @EnvironmentObject var model: ConsoleModel
    @EnvironmentObject var settings: Settings
    @Environment(\.padTheme) private var t

    var body: some View {
        let engaged = [PadKey.up, .down, .left, .right].contains { model.pressed == $0 || model.holding == $0 }
        ZStack(alignment: .topLeading) {
            Rectangle().fill(t.cross)
                .frame(width: b, height: b).offset(x: b, y: b)
                .opacity(op(engaged))
            arm(.up, .glyph(.prevEp, 16, 1.9), col: 1, row: 0, radii: .init(topLeading: 9, topTrailing: 9))
            arm(.left, .glyph(.back, 13, 2), col: 0, row: 1, radii: .init(topLeading: 9, bottomLeading: 9))
            arm(.right, rightLabel, col: 2, row: 1, radii: .init(bottomTrailing: 9, topTrailing: 9))
            arm(.down, .glyph(.nextEp, 16, 1.9), col: 1, row: 2, radii: .init(bottomLeading: 9, bottomTrailing: 9))
            hub
        }
        .frame(width: 3 * b, height: 3 * b, alignment: .topLeading)
        .saturation(engaged || model.holding != nil ? 1 : 0.85)
        .overlay(alignment: .topLeading) { backKey }
    }

    /// 返回：放在十字键左上角的空格里，和 iPhone 画面上 < 的方位一致
    private var backKey: some View {
        let down = model.pressed == .back
        let size = (b * 0.75).rounded()
        return KeyCapView(bg: down ? t.keyDown : t.key, ink: t.keyInk, down: down, radius: 8) {
            KeyLabel.glyph(.exit, 11, 2.2).view
        }
        .frame(width: size, height: size)
        .opacity(op(model.isHot(.back)))
        .pad(.back)
        .onHover { model.hover(.key(.back), $0) }
    }

    private var fast: Bool { model.holding == .right }

    private var rightLabel: KeyLabel { fast ? .text("2×", 11, .heavy) : .glyph(.fwd, 13, 2) }

    private func op(_ hot: Bool) -> Double {
        if !settings.enabled { return 0.4 }
        return model.active || hot ? 1 : 0.2
    }

    private func arm(_ k: PadKey, _ label: KeyLabel, col: CGFloat, row: CGFloat, radii: RectangleCornerRadii) -> some View {
        let down = model.pressed == k || model.holding == k
        let charging = k == .right && model.pressed == .right && !fast
        var bg = down ? t.crossDown : t.cross
        var ink = t.crossInk
        if charging { bg = t.charge; ink = t.spaceInk }
        if k == .right && fast { bg = t.space; ink = t.spaceInk }
        let shape = UnevenRoundedRectangle(cornerRadii: radii, style: .continuous)
        return ZStack(alignment: .bottomLeading) {
            shape.fill(bg)
            if k == .right { ChargeBar(charging: charging) }
            label.view.foregroundStyle(ink).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: b, height: b)
        .clipShape(shape)
        .contentShape(shape)
        .opacity(op(model.isHot(k)))
        .offset(x: col * b, y: row * b)
        .animation(.easeOut(duration: 0.1), value: down)
        .pad(k)
        .onHover { model.hover(.key(k), $0) }
    }

    private var hub: some View {
        Button {
            settings.enabled.toggle()
            if !settings.enabled { KeyTap.shared.reset() }
        } label: {
            // 和系统设置里的开关同一个样子：圆钮在右、轨道薄荷 = 开；圆钮在左、轨道变灰 = 关
            ZStack(alignment: settings.enabled ? .trailing : .leading) {
                Capsule().fill(settings.enabled ? t.space : t.switchOff)
                Circle().fill(.white)
                    .overlay(Circle().strokeBorder(.black.opacity(0.18), lineWidth: 0.5))
                    .frame(width: 10, height: 10)
                    .padding(2)
            }
            .frame(width: 24, height: 14)
            .animation(.easeOut(duration: 0.15), value: settings.enabled)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { model.hover(.hub, $0) }
        .opacity(settings.enabled && !model.active ? 0.2 : 1)
        .offset(x: b + (b - 24) / 2, y: b + (b - 14) / 2)
    }
}

/// → 键底部的蓄力条：按下 0.3 秒内填满，满了即进入 2 倍速。
struct ChargeBar: View {
    let charging: Bool
    @State private var full = false

    var body: some View {
        GeometryReader { g in
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: 0x178A6C))
                .frame(width: max(0, (g.size.width - 8) * (full ? 1 : 0)), height: 3)
                .position(x: 4 + (g.size.width - 8) * (full ? 1 : 0) / 2, y: g.size.height - 5.5)
        }
        .opacity(charging ? 1 : 0)
        .onChange(of: charging, initial: true) { _, on in
            if on {
                full = false
                withAnimation(.linear(duration: Settings.shared.longPress)) { full = true }
            } else {
                full = false
            }
        }
    }
}

/// 右侧四键：F 全屏 / C 清屏 / ⌘ 系统快捷键 / 加宽的 space。
struct FaceButtons: View {
    let b: CGFloat
    @EnvironmentObject var model: ConsoleModel
    @EnvironmentObject var settings: Settings
    @EnvironmentObject var mirror: MirrorState
    @Environment(\.padTheme) private var t

    var body: some View {
        ZStack(alignment: .topLeading) {
            key(.fullscreen, .glyph(.full, 9, 1.8), "F", x: b, y: 0, w: b)
            key(.clean, .glyph(.clean, 9, 1.5), "C", x: 0, y: b, w: b)
            if settings.showSystemKeys { cmdKey }
            let w = (b * 1.75).rounded()
            key(.play, .glyph(model.paused ? .play : .pause, 11, 0), "space",
                x: (1.5 * b - w / 2).rounded(), y: 2 * b, w: w)
        }
        .frame(width: 3 * b, height: 3 * b, alignment: .topLeading)
    }

    private func op(_ hot: Bool) -> Double {
        if !settings.enabled { return 0.4 }
        return model.active || hot ? 1 : 0.2
    }

    private func key(_ k: PadKey, _ icon: KeyLabel, _ letter: String,
                     x: CGFloat, y: CGFloat, w: CGFloat) -> some View {
        let down = model.pressed == k
        let isSpace = k == .play
        let bg = isSpace ? (down ? t.space : t.key) : (down ? t.keyDown : t.key)
        let ink = isSpace && down ? t.spaceInk : t.keyInk
        return KeyCapView(bg: bg, ink: ink, down: down, radius: isSpace ? 10 : 11) {
            icon.view.offset(y: -5)
            Text(letter).font(.system(size: 10, weight: .bold)).opacity(0.85)
                .frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 3)
        }
        .frame(width: w - 2, height: b - 2)
        .opacity(op(model.isHot(k)))
        .pad(k)
        .onHover { model.hover(.key(k), $0) }
        .offset(x: x + 1, y: y + 1)
    }

    private var cmdKey: some View {
        let open = model.showSystem
        return Button {
            model.wake()
            model.showSystem.toggle()
            ConsoleController.shared.reposition()
        } label: {
            KeyCapView(bg: open ? t.keyDown : t.key, ink: t.keyInk, down: false, radius: 11) {
                Text("⌘").font(.system(size: 14, weight: .semibold))
            }
            .frame(width: b - 2, height: b - 2)
        }
        .buttonStyle(.plain)
        .onHover { model.hover(.cmd, $0) }
        .opacity(op(open))
        .offset(x: 2 * b + 1, y: b + 1)
    }
}

struct KeyCapView<Content: View>: View {
    let bg: Color, ink: Color, down: Bool, radius: CGFloat
    @ViewBuilder let content: () -> Content
    @Environment(\.padTheme) private var t

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack { content() }
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(shape.fill(bg))
            .overlay(shape.strokeBorder(t.keyEdge, lineWidth: t.edgeWidth))
            .scaleEffect(down ? 0.94 : 1)
            .animation(.easeOut(duration: 0.08), value: down)
            .contentShape(shape)
    }
}

struct HelpButton: View {
    @EnvironmentObject var model: ConsoleModel
    @Environment(\.padTheme) private var t

    var body: some View {
        Button {
            model.toggleHelp()
        } label: {
            Text("?")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(model.showHelp ? t.spaceInk : t.keyInk)
                .frame(width: HelpButton.size, height: HelpButton.size)
                .background(Circle().fill(model.showHelp ? t.space : t.key))
                .overlay(Circle().strokeBorder(t.keyEdge, lineWidth: t.edgeWidth))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { model.hover(.help, $0) }
        .opacity(model.active || model.showHelp ? 1 : 0.2)
    }

    static let size: CGFloat = 20
}

// MARK: - 图标（按设计稿的 14×14 线稿画）

enum GlyphKind { case prevEp, nextEp, back, fwd, full, clean, play, pause, exit }

enum KeyLabel {
    case glyph(GlyphKind, CGFloat, CGFloat)   // 图标、尺寸、线宽（设计稿单位；0 = 实心）
    case text(String, CGFloat, Font.Weight)

    @ViewBuilder var view: some View {
        switch self {
        case let .glyph(kind, size, stroke):
            GlyphView(kind: kind, size: size, stroke: stroke)
        case let .text(s, size, weight):
            Text(s).font(.system(size: size, weight: weight))
        }
    }
}

struct GlyphView: View {
    let kind: GlyphKind, size: CGFloat, stroke: CGFloat

    var body: some View {
        let shape = GlyphShape(kind: kind)
        Group {
            if stroke == 0 {
                shape.fill()
            } else {
                shape.stroke(style: StrokeStyle(lineWidth: stroke * size / 14, lineCap: .round, lineJoin: .round))
            }
        }
        .frame(width: size, height: size)
    }
}

struct GlyphShape: Shape {
    let kind: GlyphKind

    func path(in rect: CGRect) -> Path {
        var p = Path()
        func l(_ pts: [(CGFloat, CGFloat)]) {
            p.move(to: CGPoint(x: pts[0].0, y: pts[0].1))
            for q in pts.dropFirst() { p.addLine(to: CGPoint(x: q.0, y: q.1)) }
        }
        var unit: CGFloat = 14
        switch kind {
        case .prevEp:
            l([(4.5, 3), (9.5, 3)])
            p.addRoundedRect(in: CGRect(x: 2.5, y: 5.5, width: 9, height: 6.5), cornerSize: CGSize(width: 1.4, height: 1.4))
            l([(5.3, 9.6), (7, 7.9), (8.7, 9.6)])
        case .nextEp:
            l([(4.5, 11), (9.5, 11)])
            p.addRoundedRect(in: CGRect(x: 2.5, y: 2, width: 9, height: 6.5), cornerSize: CGSize(width: 1.4, height: 1.4))
            l([(5.3, 4.4), (7, 6.1), (8.7, 4.4)])
        case .back:
            l([(7, 3.5), (3.5, 7), (7, 10.5)]); l([(11, 3.5), (7.5, 7), (11, 10.5)])
        case .fwd:
            l([(3, 3.5), (6.5, 7), (3, 10.5)]); l([(7, 3.5), (10.5, 7), (7, 10.5)])
        case .exit:
            l([(9, 2.5), (4.5, 7), (9, 11.5)])
        case .full:
            l([(2, 5), (2, 2), (5, 2)]); l([(9, 2), (12, 2), (12, 5)])
            l([(12, 9), (12, 12), (9, 12)]); l([(5, 12), (2, 12), (2, 9)])
        case .clean:
            p.move(to: CGPoint(x: 1.5, y: 7))
            p.addCurve(to: CGPoint(x: 7, y: 3), control1: CGPoint(x: 1.5, y: 7), control2: CGPoint(x: 3.5, y: 3))
            p.addCurve(to: CGPoint(x: 12.5, y: 7), control1: CGPoint(x: 10.5, y: 3), control2: CGPoint(x: 12.5, y: 7))
            p.addCurve(to: CGPoint(x: 7, y: 11), control1: CGPoint(x: 12.5, y: 7), control2: CGPoint(x: 10.5, y: 11))
            p.addCurve(to: CGPoint(x: 1.5, y: 7), control1: CGPoint(x: 3.5, y: 11), control2: CGPoint(x: 1.5, y: 7))
            p.closeSubpath()
            p.addEllipse(in: CGRect(x: 5.4, y: 5.4, width: 3.2, height: 3.2))
            l([(2.5, 12), (11.5, 2)])
        case .play:
            unit = 16
            l([(4, 2.5), (4, 13.5), (13, 8)]); p.closeSubpath()
        case .pause:
            unit = 16
            p.addRoundedRect(in: CGRect(x: 4, y: 3, width: 2.6, height: 10), cornerSize: CGSize(width: 0.8, height: 0.8))
            p.addRoundedRect(in: CGRect(x: 9.4, y: 3, width: 2.6, height: 10), cornerSize: CGSize(width: 0.8, height: 0.8))
        }
        let s = rect.width / unit
        return p.applying(CGAffineTransform(scaleX: s, y: s).translatedBy(x: rect.minX / s, y: rect.minY / s))
    }
}

// MARK: - 说明引线（画在手柄外侧，不盖住画面）

struct CalloutView: View {
    @EnvironmentObject var model: ConsoleModel
    @EnvironmentObject var state: CalloutState
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let t = PadTheme.of(scheme)
        let line = scheme == .dark
            ? Color(red: 244/255, green: 239/255, blue: 234/255, opacity: 0.62)
            : Color(red: 42/255, green: 37/255, blue: 34/255, opacity: 0.78)
        let o = state.frame.origin
        let labels = model.showHelp || model.hoverKey != nil
        ZStack(alignment: .topLeading) {
            if labels {
                // ⌘ 列表打开时，右侧那组标签让位给列表
                ForEach(state.items.filter { !(model.showSystem && $0.right) }) { c in
                    let hot = model.hoverKey == c.id
                    let dim = model.hoverKey != nil && !hot
                    Path { p in p.addLines(c.points.map { CGPoint(x: $0.x - o.x, y: $0.y - o.y) }) }
                        .stroke(hot ? t.space : line,
                                style: StrokeStyle(lineWidth: hot ? 2 : 1.5, lineCap: .round, lineJoin: .round))
                        .opacity(dim ? 0.3 : 1)
                    CalloutLabel(text: c.text, key: c.key, hot: hot)
                        .frame(width: 240, height: 24, alignment: c.extendsRight ? .leading : .trailing)
                        .offset(x: c.end.x - o.x - (c.extendsRight ? 0 : 240), y: c.end.y - o.y - 12)
                        .opacity(dim ? 0.45 : 1)
                }
            }
            if model.showSystem, let card = state.card {
                if !state.cardLine.isEmpty {
                    Path { p in p.addLines(state.cardLine.map { CGPoint(x: $0.x - o.x, y: $0.y - o.y) }) }
                        .stroke(t.space, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
                SystemKeysCard()
                    .offset(x: card.minX - o.x, y: card.minY - o.y)
            }
        }
        .frame(width: state.frame.width, height: state.frame.height, alignment: .topLeading)
        .animation(.easeOut(duration: 0.15), value: labels)
        .animation(.easeOut(duration: 0.12), value: model.hoverKey)
        .environment(\.padTheme, t)
    }
}

struct CalloutLabel: View {
    let text: String, key: String, hot: Bool
    @Environment(\.padTheme) private var t

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        HStack(spacing: 6) {
            Text(text).font(.system(size: 12, weight: .medium)).lineLimit(1)
            Text(key)
                .font(.system(size: 10.5, weight: .bold))
                .padding(.horizontal, 4)
                .frame(minWidth: 18, minHeight: 16)
                .background(RoundedRectangle(cornerRadius: 4).fill(t.capPop))
        }
        .foregroundStyle(t.popInk)
        .padding(.leading, 9).padding(.trailing, 4)
        .frame(height: 24)
        .background(shape.fill(t.pop))
        .overlay(shape.strokeBorder(hot ? t.space : t.popEdge, lineWidth: hot ? 1.5 : 0.5))
        .shadow(color: .black.opacity(0.22), radius: 6, y: 3)
        .fixedSize()
    }
}

struct SystemKeysCard: View {
    static let size = CGSize(width: 176, height: 186)
    @Environment(\.padTheme) private var t
    private let rows: [(String, String)] = [
        ("⌘1", "主屏幕"), ("⌘2", "App 切换器"), ("⌘3", "搜索"),
        ("⌘+ / ⌘−", "窗口变大/变小"), ("⌘0", "实际大小"), ("⇧ 滚动", "左右滑动"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("iPhone 镜像自带").font(.system(size: 11, weight: .semibold)).opacity(0.7)
            ForEach(rows, id: \.0) { row in
                HStack(spacing: 8) {
                    Text(row.0)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 5)
                        .frame(minWidth: 40, minHeight: 18)
                        .background(RoundedRectangle(cornerRadius: 4).fill(t.capPop))
                    Text(row.1)
                }
            }
        }
        .font(.system(size: 11.5))
        .foregroundStyle(t.popInk)
        .padding(.vertical, 9).padding(.horizontal, 11)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(t.pop))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(t.space, lineWidth: 1.5))
        .shadow(color: .black.opacity(0.35), radius: 14, y: 10)
    }
}
