// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "FillMyCode",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "FillMyCodeCore"),
        .executableTarget(name: "FillMyCode", dependencies: ["FillMyCodeCore"]),
        .testTarget(name: "FillMyCodeCoreTests", dependencies: ["FillMyCodeCore"]),
    ]
)
