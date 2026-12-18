// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WiseAI",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "WiseAI", path: "Sources/WiseAI",
                          swiftSettings: [.enableUpcomingFeature("BareSlashRegexLiterals")])
    ]
)
