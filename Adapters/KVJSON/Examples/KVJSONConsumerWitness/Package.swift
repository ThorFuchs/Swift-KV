// swift-tools-version: 6.4
// SPDX-License-Identifier: Apache-2.0
import PackageDescription
let package = Package(
    name: "KVJSONConsumerWitness",
    dependencies: [
        .package(path: "../.."),
        .package(path: "../../../.."),
        .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", exact: "1.13.0")
    ],
    targets: [.executableTarget(name: "KVJSONConsumerWitness", dependencies: [
        .product(name: "KVJSON", package: "KVJSON"),
        .product(name: "KV", package: "Swift-KV"),
        .product(name: "JSON", package: "Swift-JSON")
    ])],
    swiftLanguageModes: [.v6]
)
