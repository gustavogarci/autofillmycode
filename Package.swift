// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AutoFillMyCode",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "AutoFillMyCodeCore"),
        .executableTarget(name: "AutoFillMyCode", dependencies: ["AutoFillMyCodeCore"]),
        .testTarget(name: "AutoFillMyCodeCoreTests", dependencies: ["AutoFillMyCodeCore"]),
    ]
)
