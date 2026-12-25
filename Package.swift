// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Tallshot",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "TallshotCore"),
        .executableTarget(name: "Tallshot", dependencies: ["TallshotCore"]),
        .testTarget(name: "TallshotCoreTests", dependencies: ["TallshotCore"]),
        .testTarget(name: "TallshotTests", dependencies: ["Tallshot", "TallshotCore"]),
    ],
    swiftLanguageModes: [.v5]
)
