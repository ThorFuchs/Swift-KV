// swift-tools-version: 6.4
import PackageDescription
let package = Package(
    name: "KVSurfaceExperiment",
    dependencies: [.package(path: "../..")],
    targets: [.executableTarget(
        name: "BuilderWitness",
        dependencies: [.product(name: "KV", package: "Swift-KV")],
        path: ".", sources: ["BuilderWitness.swift"]
    )],
    swiftLanguageModes: [.v6]
)
