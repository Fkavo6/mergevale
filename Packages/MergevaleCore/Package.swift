// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MergevaleCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "MergevaleCore", targets: ["MergevaleCore"]),
    ],
    targets: [
        .target(name: "MergevaleCore"),
        .testTarget(
            name: "MergevaleCoreTests",
            dependencies: ["MergevaleCore"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
