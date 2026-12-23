// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TouchIDRestDay",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "RestDayCore"),
        .executableTarget(name: "TouchIDRestDay", dependencies: ["RestDayCore"]),
        .testTarget(name: "RestDayCoreTests", dependencies: ["RestDayCore"]),
    ]
)
