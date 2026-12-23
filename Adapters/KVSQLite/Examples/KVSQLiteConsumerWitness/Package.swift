// swift-tools-version: 6.4
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

let package = Package(
    name: "KVSQLiteConsumerWitness",
    platforms: [.macOS(.v15), .iOS(.v18)],
    dependencies: [
        .package(path: "../.."),
        .package(path: "../../../.."),
        .package(path: "../../../KVJSON"),
        .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", exact: "1.13.0"),
        .package(url: "https://github.com/ThorFuchs/Swift-SQLite.git", exact: "1.7.0")
    ],
    targets: [.executableTarget(name: "KVSQLiteConsumerWitness", dependencies: [
        .product(name: "KVSQLite", package: "KVSQLite"),
        .product(name: "KV", package: "Swift-KV"),
        .product(name: "KVJSON", package: "KVJSON"),
        .product(name: "JSON", package: "Swift-JSON"),
        .product(name: "SQLiteSwift", package: "Swift-SQLite")
    ])],
    swiftLanguageModes: [.v6]
)
