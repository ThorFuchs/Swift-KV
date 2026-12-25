// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "KVWorkloads",
    platforms: [.macOS(.v15), .iOS(.v18)],
    dependencies: [.package(path: "../..")],
    targets: [.executableTarget(
        name: "KVWorkloads",
        dependencies: [.product(name: "KV", package: "Swift-KV")]
    )],
    swiftLanguageModes: [.v6]
)
