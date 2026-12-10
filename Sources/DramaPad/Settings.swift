import Foundation
import CoreGraphics

/// 某个短剧 App 在 iPhone 镜像窗口里的按钮位置与手势参数。
/// 所有坐标都是窗口相对比例（0~1），窗口被移动或缩放也能用。
/// 默认值来自作者在红果短剧上的实测（见 iphone_mirror_video.lua）。
struct AppProfile: Codable, Equatable, Identifiable {
    var id: String
    var name: String

    // 切集：一串不带 phase 的像素滚动，一次恰好翻一页
    var stepPixels: Double = 40
    var steps: Int = 20
    var stepInterval: Double = 0.015
    var nextDirection: Double = -1      // 负 dy = 下一集
    var cooldown: Double = 0.45

    // 快进 / 后退：在进度条上相对拖动
    var seekSeconds: Double = 5
    var episodeSecs: Double = 38        // 读不到真实时长，用估计值换算拖动距离
    var barY: Double = 0.876
    var barLeft: Double = 0.04
    var barRight: Double = 0.92

    // 点击位置
    var playPoint = CGPoint(x: 0.5, y: 0.45)     // 单击中部 = 暂停/播放
    var cleanPoint = CGPoint(x: 0.862, y: 0.912) // 右下角清屏按钮
    // 竖屏剧内左上角的返回箭头 <。按整个窗口框（含顶部隐藏标题栏）的截图实测
    var backPoint = CGPoint(x: 0.10, y: 0.143)
    // 首页推荐流底部的「观看完整短剧」。避开它下沿的进度条
    var watchFullPoint = CGPoint(x: 0.30, y: 0.862)
    // 长按右侧 = 2 倍速。按住 → 期间鼠标一直停在这里，所以贴右边缘、偏上，
    // 避开画面中央和右侧下方的点赞 / 收藏 / 分享按钮列
    var holdPoint = CGPoint(x: 0.95, y: 0.35)

    // 全屏：竖屏下横屏视频下方的「全屏观看」；横屏下左上角返回箭头（工具栏显示时才有）
    var fullscreenPoint = CGPoint(x: 0.5, y: 0.628)
    // 注意：比例是相对辅助功能读到的窗口框，它比可见窗口高出顶部约 37pt 的隐藏标题栏，
    // 所以不能直接用截图里量的比例（实测按截图量的 (0.12, 0.11) 会点到状态栏）
    var exitFullscreenPoint = CGPoint(x: 0.135, y: 0.197)

    // 横屏全屏：工具栏显示时单击中心 = 暂停/播放，隐藏时先单击唤出再单击；单击非中心 = 切换工具栏
    var landscapePlayPoint = CGPoint(x: 0.5, y: 0.5)
    var landscapeCleanPoint = CGPoint(x: 0.35, y: 0.3)
    var landscapeCenterRadius: Double = 0.12     // 中心区半径（窗口宽高比例）
    var toolbarAutoHide: Double = 4.3            // 工具栏显示后自动隐藏的秒数（播放、暂停都一样，实测 4~5 秒）
    var toolbarVisibleOnEnter = false            // 刚进入横屏时工具栏是否显示
    var landscapePauseMode = "auto"              // double / auto / show，见 Actions.togglePlay
    var doubleClickHold: Double = 0.09           // 双击每下按住多久
    var doubleClickGap: Double = 0.15            // 双击两下之间的间隔
    var clickHold: Double = 0.09                 // 单击按住多久，和双击的每一下一致
    var clickSettle: Double = 0.12               // 点击前先移动光标并等待，让 iPhone 镜像同步指针位置
    var exitRetryDelay: Double = 0.7             // 退出全屏：第一次点 < 唤出工具栏后，等多久再点第二下（实测 0.6 可用、0.35 太快）
    var toolbarShowDelay: Double = 0.8           // 唤出工具栏后等多久再点暂停按钮

    static let hongguo = AppProfile(id: "hongguo", name: "红果短剧")
}

/// 用户设置，持久化在 UserDefaults。尽量少：默认值即可直接用。
final class Settings: ObservableObject {
    static let shared = Settings()

    private enum Key {
        static let enabled = "enabled"
        static let showConsole = "showConsole"
        static let showSystemKeys = "showSystemKeys"
        static let onboarded = "onboarded"
    }

    private let ud = UserDefaults.standard

    @Published var enabled: Bool { didSet { ud.set(enabled, forKey: Key.enabled) } }
    @Published var showConsole: Bool { didSet { ud.set(showConsole, forKey: Key.showConsole) } }
    @Published var showSystemKeys: Bool { didSet { ud.set(showSystemKeys, forKey: Key.showSystemKeys) } }
    @Published var onboarded: Bool { didSet { ud.set(onboarded, forKey: Key.onboarded) } }

    // 暂不开放设置的参数
    let longPress: TimeInterval = 0.3
    let mouseNextButton: Int64 = 3      // MX Master 后退侧键
    let mousePrevButton: Int64 = 4      // MX Master 前进侧键
    /// 当前 App 的参数。横屏的计时参数可用 `defaults write com.hidawnllc.dramapad <key> <秒>` 临时覆盖，
    /// 每次读取都生效，方便实测校准而不用重新打包（重新打包会让辅助功能授权失效）。
    var profile: AppProfile {
        var p = AppProfile.hongguo
        if let v = ud.object(forKey: "toolbarShowDelay") as? Double { p.toolbarShowDelay = v }
        if let v = ud.object(forKey: "toolbarAutoHide") as? Double { p.toolbarAutoHide = v }
        if let v = ud.object(forKey: "exitRetryDelay") as? Double { p.exitRetryDelay = v }
        if let v = ud.object(forKey: "clickHold") as? Double { p.clickHold = v }
        if let v = ud.object(forKey: "clickSettle") as? Double { p.clickSettle = v }
        if let x = ud.object(forKey: "holdX") as? Double { p.holdPoint.x = x }
        if let y = ud.object(forKey: "holdY") as? Double { p.holdPoint.y = y }
        if let x = ud.object(forKey: "backX") as? Double { p.backPoint.x = x }
        if let y = ud.object(forKey: "backY") as? Double { p.backPoint.y = y }
        if let x = ud.object(forKey: "watchFullX") as? Double { p.watchFullPoint.x = x }
        if let y = ud.object(forKey: "watchFullY") as? Double { p.watchFullPoint.y = y }
        if let x = ud.object(forKey: "exitFullscreenX") as? Double,
           let y = ud.object(forKey: "exitFullscreenY") as? Double { p.exitFullscreenPoint = CGPoint(x: x, y: y) }
        if let v = ud.object(forKey: "doubleClickHold") as? Double { p.doubleClickHold = v }
        if let v = ud.object(forKey: "doubleClickGap") as? Double { p.doubleClickGap = v }
        if let v = ud.string(forKey: "landscapePauseMode") { p.landscapePauseMode = v }
        return p
    }

    private init() {
        ud.register(defaults: [
            Key.enabled: true,
            Key.showConsole: true,
            Key.showSystemKeys: true,
            Key.onboarded: false,
        ])
        enabled = ud.bool(forKey: Key.enabled)
        showConsole = ud.bool(forKey: Key.showConsole)
        showSystemKeys = ud.bool(forKey: Key.showSystemKeys)
        onboarded = ud.bool(forKey: Key.onboarded)
    }
}
