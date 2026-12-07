// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StationCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "StationCore", targets: ["StationCore"])],
    targets: [
        .target(name: "StationCore"),
        .testTarget(name: "StationCoreTests", dependencies: ["StationCore"])
    ]
)
