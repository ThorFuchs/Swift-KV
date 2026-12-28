// swift-tools-version: 6.4
// The programs on the website. The site build runs them against the documented release.
import PackageDescription

let package = Package(
    name: "Example",
    platforms: [.macOS(.v15)],
    dependencies: [.package(name: "Swift-KV", path: "../../..")],
    targets: ["Presence", "Keys", "Import"].map {
        .executableTarget(name: $0, dependencies: [.product(name: "KV", package: "Swift-KV")])
    },
    swiftLanguageModes: [.v6]
)
