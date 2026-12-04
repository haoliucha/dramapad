// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "DramaPad",
    platforms: [.macOS(.v15)],
    targets: [
        .executableTarget(
            name: "DramaPad",
            path: "Sources/DramaPad",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
