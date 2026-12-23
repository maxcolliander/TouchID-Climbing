// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TouchIDClimbing",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "ClimbingCore"),
        .executableTarget(name: "TouchIDClimbing", dependencies: ["ClimbingCore"]),
        .testTarget(name: "ClimbingCoreTests", dependencies: ["ClimbingCore"]),
    ]
)
