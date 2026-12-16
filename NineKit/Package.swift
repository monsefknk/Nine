// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NineKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "NineKit", targets: ["NineKit"])],
    targets: [
        .target(name: "NineKit"),
        .testTarget(name: "NineKitTests", dependencies: ["NineKit"]),
    ]
)
