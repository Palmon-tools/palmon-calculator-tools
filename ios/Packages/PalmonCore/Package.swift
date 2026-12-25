// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PalmonCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [.library(name: "PalmonCore", targets: ["PalmonCore"])],
    targets: [
        .target(name: "PalmonCore"),
        .testTarget(name: "PalmonCoreTests", dependencies: ["PalmonCore"], resources: [.process("Fixtures")])
    ]
)
