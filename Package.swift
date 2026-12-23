// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TouchIDBouldering",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "BoulderingCore"),
        .executableTarget(name: "TouchIDBouldering", dependencies: ["BoulderingCore"]),
        .testTarget(name: "BoulderingCoreTests", dependencies: ["BoulderingCore"]),
    ]
)
