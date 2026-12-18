// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Swift-KV",
    platforms: [.macOS(.v15), .iOS(.v18)],
    products: [.library(name: "KV", targets: ["KV"])],
    dependencies: [],
    targets: [
        .target(name: "KV"),
        .testTarget(name: "KVTests", dependencies: ["KV"], resources: [.copy("Fixtures")])
    ],
    swiftLanguageModes: [.v6]
)
