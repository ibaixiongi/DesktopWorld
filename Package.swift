// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DesktopWorld",
    defaultLocalization: "zh-Hans",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "DesktopWorld", targets: ["DesktopWorld"]),
        .executable(name: "WorldPreview", targets: ["WorldPreview"]),
    ],
    targets: [
        .target(name: "WorldCore"),
        .target(name: "MacSignals", dependencies: ["WorldCore"]),
        .target(name: "WorldArt", dependencies: ["WorldCore"]),
        .executableTarget(name: "DesktopWorld", dependencies: ["WorldCore", "WorldArt", "MacSignals"]),
        .executableTarget(name: "WorldPreview", dependencies: ["WorldCore", "WorldArt"]),
        .testTarget(name: "WorldTests", dependencies: ["WorldCore", "WorldArt", "MacSignals"]),
    ]
)
