// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "KVConsumerWitness",
    dependencies: [.package(path: "../..")],
    targets: [.executableTarget(name: "KVConsumerWitness",
                                dependencies: [.product(name: "KV", package: "Swift-KV")])],
    swiftLanguageModes: [.v6]
)
