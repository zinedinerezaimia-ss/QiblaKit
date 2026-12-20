// swift-tools-version:5.7
import PackageDescription

let package = Package(
    name: "QiblaKit",
    platforms: [.iOS(.v16), .macOS(.v13), .watchOS(.v9), .tvOS(.v16)],
    products: [
        .library(name: "QiblaKit", targets: ["QiblaKit"])
    ],
    targets: [
        .target(name: "QiblaKit"),
        .testTarget(name: "QiblaKitTests", dependencies: ["QiblaKit"])
    ]
)
