// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "WatchCore",
    // macOS is here so that `swift test` runs on a Mac without a watch.
    platforms: [.watchOS(.v10), .macOS(.v14)],
    products: [
        .library(name: "WatchCore", targets: ["WatchCore"]),
        .library(name: "WatchUI", targets: ["WatchUI"]),
    ],
    targets: [
        .target(name: "WatchCore"),
        .target(name: "WatchUI", dependencies: ["WatchCore"], resources: [.copy("Fonts")]),
        .testTarget(name: "WatchCoreTests", dependencies: ["WatchCore"]),
        .testTarget(name: "WatchUITests", dependencies: ["WatchUI"]),
    ]
)
