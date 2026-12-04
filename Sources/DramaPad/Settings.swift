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
    var holdPoint = CGPoint(x: 0.85, y: 0.5)     // 长按右侧 = 2 倍速

    static let hongguo = AppProfile(id: "hongguo", name: "红果短剧")
}

/// 用户设置，持久化在 UserDefaults。尽量少：默认值即可直接用。
final class Settings: ObservableObject {
    static let shared = Settings()

    private enum Key {
        static let enabled = "enabled"
        static let showConsole = "showConsole"
        static let dockLeft = "dockLeft"
        static let showSystemKeys = "showSystemKeys"
        static let onboarded = "onboarded"
    }

    private let ud = UserDefaults.standard

    @Published var enabled: Bool { didSet { ud.set(enabled, forKey: Key.enabled) } }
    @Published var showConsole: Bool { didSet { ud.set(showConsole, forKey: Key.showConsole) } }
    @Published var dockLeft: Bool { didSet { ud.set(dockLeft, forKey: Key.dockLeft) } }
    @Published var showSystemKeys: Bool { didSet { ud.set(showSystemKeys, forKey: Key.showSystemKeys) } }
    @Published var onboarded: Bool { didSet { ud.set(onboarded, forKey: Key.onboarded) } }

    // 暂不开放设置的参数
    let longPress: TimeInterval = 0.3
    let mouseNextButton: Int64 = 3      // MX Master 后退侧键
    let mousePrevButton: Int64 = 4      // MX Master 前进侧键
    var profile: AppProfile = .hongguo

    private init() {
        ud.register(defaults: [
            Key.enabled: true,
            Key.showConsole: true,
            Key.dockLeft: false,
            Key.showSystemKeys: true,
            Key.onboarded: false,
        ])
        enabled = ud.bool(forKey: Key.enabled)
        showConsole = ud.bool(forKey: Key.showConsole)
        dockLeft = ud.bool(forKey: Key.dockLeft)
        showSystemKeys = ud.bool(forKey: Key.showSystemKeys)
        onboarded = ud.bool(forKey: Key.onboarded)
    }
}
