// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "LunulaKit",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "LunulaKit", targets: ["LunulaKit"])
    ],
    targets: [
        .target(name: "LunulaKit"),
        .testTarget(name: "LunulaKitTests", dependencies: ["LunulaKit"]),
    ]
)
