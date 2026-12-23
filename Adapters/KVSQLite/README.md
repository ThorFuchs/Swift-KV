# KVSQLite — experimental adapter

Stores Swift-KV maps with Swift-JSON values in a SQLite database that the application
owns. A separate SwiftPM manifest with exact pins: Swift-JSON 1.13.0, Swift-SQLite 1.7.0
and the local KV root. The root package is unchanged and stays dependency-free.
Standalone distribution is not admitted.

```swift
let database = try await SQLiteDatabase.open(
    SQLiteConfiguration(path: path), migrations: [KVSQLiteSchema.migration(version: 1)])
let settings = try KVSQLiteMap(identity: KVKey("settings"))
let theme = try KVKey("theme")

try await database.kvWrite { tx in
    try settings.put(.string("dark"), for: theme, in: tx)
}
let value = try await database.kvRead { tx in try settings.lookup(theme, in: tx) }
```

```sh
swift test --package-path Adapters/KVSQLite
swift run --package-path Adapters/KVSQLite/Examples/KVSQLiteConsumerWitness
```

- [Storage contract](../../Specification/KV-K2-SQLite.md)
- [DocC](Sources/KVSQLite/KVSQLite.docc/KVSQLite.md)
- [Independent consumer](Examples/KVSQLiteConsumerWitness/Sources/KVSQLiteConsumerWitness/main.swift)
