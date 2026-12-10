import AppKit
import CoreGraphics

/// 全局拦截按键与鼠标侧键。只在 iPhone 镜像位于前台、且快捷键开启时生效，
/// 命中的事件会被吞掉，不再传给 iPhone。不记录任何按键内容。
final class KeyTap {
    static let shared = KeyTap()

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    private var rightTimer: DispatchWorkItem?
    private var rightLong = false
    private var leftTimer: DispatchWorkItem?
    private var leftLong = false
    private var leftRepeat: Timer?

    private enum Code {
        static let left: Int64 = 123, right: Int64 = 124, down: Int64 = 125, up: Int64 = 126
        static let space: Int64 = 49, f: Int64 = 3, c: Int64 = 8, m: Int64 = 46, slash: Int64 = 44, escape: Int64 = 53
        static let enter: Int64 = 36, keypadEnter: Int64 = 76
    }

    var isRunning: Bool { tap.map { CGEvent.tapIsEnabled(tap: $0) } ?? false }

    /// 创建事件监听。需要「辅助功能」权限，没有权限时返回 false。
    @discardableResult
    func start() -> Bool {
        if tap != nil { return true }
        let types: [CGEventType] = [.keyDown, .keyUp, .otherMouseDown, .otherMouseUp, .leftMouseDown]
        let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
        guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                        place: .headInsertEventTap,
                                        options: .defaultTap,
                                        eventsOfInterest: mask,
                                        callback: keyTapCallback,
                                        userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
            return false
        }
        tap = t
        source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        return true
    }

    func reenable() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    /// 离开 iPhone 镜像或关闭快捷键时，收尾所有进行中的长按。
    func reset() {
        rightTimer?.cancel(); rightTimer = nil
        leftTimer?.cancel(); leftTimer = nil
        leftRepeat?.invalidate(); leftRepeat = nil
        if rightLong { Actions.shared.holdEnd() }
        rightLong = false
        leftLong = false
        let model = ConsoleController.shared.model
        model.release(.left); model.release(.right)
    }

    // MARK: - 事件处理（运行在主线程）。返回 true 表示吞掉事件。

    fileprivate func handle(type: CGEventType, event: CGEvent) -> Bool {
        let settings = Settings.shared

        // ⌃⌥M：任何时候都可开关整套快捷键（方便在 iPhone 里打字）
        if type == .keyDown, event.getIntegerValueField(.keyboardEventKeycode) == Code.m {
            let fl = event.flags
            if fl.contains(.maskControl), fl.contains(.maskAlternate), !fl.contains(.maskCommand) {
                if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    DispatchQueue.main.async {
                        settings.enabled.toggle()
                        if !settings.enabled { self.reset() }
                    }
                }
                return true
            }
        }

        guard settings.enabled, MirrorState.shared.isFront else { return false }

        // 用户自己点镜像窗口：只观察、不吞，用来修正横屏工具栏的估计
        if type == .leftMouseDown {
            observeClick(event)
            return false
        }

        if type == .keyDown || type == .keyUp {
            let fl = event.flags
            // ?（Shift + /）：开关按键说明。要在下面「带修饰键就放行」之前判断
            if event.getIntegerValueField(.keyboardEventKeycode) == Code.slash,
               fl.contains(.maskShift), settings.showConsole,
               !fl.contains(.maskCommand), !fl.contains(.maskAlternate), !fl.contains(.maskControl) {
                if type == .keyDown, event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    ConsoleController.shared.model.toggleHelp()
                }
                return true
            }
            if fl.contains(.maskCommand) || fl.contains(.maskAlternate) ||
                fl.contains(.maskControl) || fl.contains(.maskShift) { return false }
            let code = event.getIntegerValueField(.keyboardEventKeycode)
            let down = type == .keyDown
            let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0

            switch code {
            case Code.down:
                if down && !isRepeat { Remote.perform(.down) }
                return true
            case Code.up:
                if down && !isRepeat { Remote.perform(.up) }
                return true
            case Code.space:
                if down && !isRepeat { Remote.perform(.play) }
                return true
            case Code.f:
                if down && !isRepeat { Remote.perform(.fullscreen) }
                return true
            case Code.c:
                if down && !isRepeat { Remote.perform(.clean) }
                return true
            case Code.escape:
                if down && !isRepeat { Remote.perform(.back) }
                return true
            case Code.enter, Code.keypadEnter:
                if down && !isRepeat, Actions.shared.watchFull() {
                    ConsoleController.shared.model.paused = false
                }
                return true
            case Code.right:
                handleRight(down: down, isRepeat: isRepeat)
                return true
            case Code.left:
                handleLeft(down: down, isRepeat: isRepeat)
                return true
            default:
                return false
            }
        }

        // 鼠标侧键
        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        if button == settings.mouseNextButton || button == settings.mousePrevButton {
            if type == .otherMouseDown { Remote.perform(button == settings.mouseNextButton ? .down : .up) }
            return true
        }
        return false
    }

    private func observeClick(_ event: CGEvent) {
        let tagged = event.getIntegerValueField(.eventSourceUserData) == Actions.marker
        dpLog.notice("leftMouseDown tagged=\(tagged) clickState=\(event.getIntegerValueField(.mouseEventClickState))")
        guard !tagged else { return }
        let p = event.location
        let clickState = event.getIntegerValueField(.mouseEventClickState)
        // 查窗口位置要走辅助功能接口，放到回调之后做，不拖慢点击本身
        DispatchQueue.main.async {
            guard let f = Mirror.frame() else { return }
            MirrorState.shared.updateOrientation(f)
            guard Mirror.isLandscape(f), f.contains(p) else { return }
            let ratio = CGPoint(x: (p.x - f.minX) / f.width, y: (p.y - f.minY) / f.height)
            ToolbarTracker.shared.userClicked(at: ratio, clickState: clickState)
        }
    }

    /// 短按 →：快进 N 秒；按住 →：2 倍速，松开恢复。
    func handleRight(down: Bool, isRepeat: Bool) {
        let model = ConsoleController.shared.model
        if down {
            guard !isRepeat, rightTimer == nil else { return }
            rightLong = false
            model.press(.right)
            let work = DispatchWorkItem { [weak self] in
                self?.rightLong = true
                Actions.shared.holdStart()
                model.hold(.right)
            }
            rightTimer = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Settings.shared.longPress, execute: work)
        } else {
            rightTimer?.cancel(); rightTimer = nil
            if rightLong { Actions.shared.holdEnd() } else { Actions.shared.seek(1) }
            rightLong = false
            model.release(.right)
        }
    }

    /// 短按 ←：后退 N 秒；按住 ←：每 0.6 秒后退一次。
    func handleLeft(down: Bool, isRepeat: Bool) {
        let model = ConsoleController.shared.model
        if down {
            guard !isRepeat, leftTimer == nil else { return }
            leftLong = false
            model.press(.left)
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.leftLong = true
                model.hold(.left)
                Actions.shared.seek(-1)
                self.leftRepeat = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { _ in
                    Actions.shared.seek(-1)
                }
            }
            leftTimer = work
            DispatchQueue.main.asyncAfter(deadline: .now() + Settings.shared.longPress, execute: work)
        } else {
            leftTimer?.cancel(); leftTimer = nil
            leftRepeat?.invalidate(); leftRepeat = nil
            if !leftLong { Actions.shared.seek(-1) }
            leftLong = false
            model.release(.left)
        }
    }
}

private func keyTapCallback(proxy: CGEventTapProxy,
                            type: CGEventType,
                            event: CGEvent,
                            refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    guard let refcon else { return Unmanaged.passUnretained(event) }
    let me = Unmanaged<KeyTap>.fromOpaque(refcon).takeUnretainedValue()
    // 系统因超时等原因停用了监听：立刻重新启用
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        me.reenable()
        return Unmanaged.passUnretained(event)
    }
    return me.handle(type: type, event: event) ? nil : Unmanaged.passUnretained(event)
}

/// 遥控器的统一入口：键盘、鼠标侧键、控制台按钮都走这里。
enum Remote {
    static func perform(_ key: PadKey) {
        let model = ConsoleController.shared.model
        switch key {
        case .down:
            Actions.shared.swipe(1)
            model.swipeCount += 1
            model.paused = false
        case .up:
            Actions.shared.swipe(-1)
            model.paused = false
        case .play:
            Actions.shared.togglePlay()
            model.paused.toggle()
        case .clean:
            Actions.shared.toggleClean()
        case .fullscreen:
            Actions.shared.toggleFullscreen()
        case .back:
            if Actions.shared.goBack() { model.paused = false }
        case .right:
            Actions.shared.seek(1)
        case .left:
            Actions.shared.seek(-1)
        }
        model.tap(key)
    }
}
