// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Nyoi",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "NyoiCore"),
        .executableTarget(name: "Nyoi", dependencies: ["NyoiCore"]),
        .testTarget(name: "NyoiCoreTests", dependencies: ["NyoiCore"]),
        .testTarget(name: "NyoiTests", dependencies: ["Nyoi", "NyoiCore"]),
    ],
    swiftLanguageModes: [.v5]
)
