// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "MusicMonitor",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "MusicMonitor",
            targets: ["MusicMonitor"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.3.0")
    ],
    targets: [
        .executableTarget(
            name: "MusicMonitor",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser")
            ],
            path: "Sources"
        ),
        .testTarget(
            name: "MusicMonitorTests",
            dependencies: ["MusicMonitor"],
            path: "Tests"
        )
    ]
)