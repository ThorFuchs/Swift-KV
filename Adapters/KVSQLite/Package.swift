// swift-tools-version: 6.4
// SPDX-License-Identifier: Apache-2.0
import PackageDescription

let package = Package(
    name: "KVSQLite",
    platforms: [.macOS(.v15), .iOS(.v18)],
    products: [.library(name: "KVSQLite", targets: ["KVSQLite"])],
    dependencies: [
        .package(path: "../.."),
        .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", exact: "1.13.0"),
        .package(url: "https://github.com/ThorFuchs/Swift-SQLite.git", exact: "1.7.0")
    ],
    targets: [
        .target(name: "KVSQLite", dependencies: [
            .product(name: "KV", package: "Swift-KV"),
            .product(name: "JSON", package: "Swift-JSON"),
            .product(name: "SQLiteSwift", package: "Swift-SQLite")
        ]),
        .testTarget(name: "KVSQLiteTests", dependencies: [
            "KVSQLite",
            .product(name: "KV", package: "Swift-KV"),
            .product(name: "JSON", package: "Swift-JSON"),
            .product(name: "SQLiteSwift", package: "Swift-SQLite")
        ])
    ],
    swiftLanguageModes: [.v6]
)
