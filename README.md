# Swift-KV

Exact key-value mapping for Swift. A small storage-independent semantic layer,
not a new database, JSON parser or filesystem.

[Website and documentation](https://thorfuchs.github.io/Swift-KV/)

    import KV

    let composed = try KVKey("é")
    let decomposed = try KVKey("e\u{301}")
    var map = KVMap<Int?>()
    try map.insert(nil, for: composed)
    try map.insert(42, for: decomposed)
    precondition(map.count == 2)
    precondition(map.lookup(composed) == .present(nil))
    let absent = try KVKey("missing")
    precondition(map.lookup(absent) == .missing)

Key identity is exact UTF-8; NFC/NFD are distinct, case significant, no NUL,
nonempty, no path or numeric conversion. A missing association differs from
a present optional nil/JSON null. Use explicit insert, replace, put and remove; read-only subscripts and validating textual overloads delegate to the same contract.
Deterministic enumeration uses explicit unsigned UTF-8 order.
Generic values are not automatically persistent or JSON-encodable.

## Package

```swift
.package(url: "https://github.com/ThorFuchs/Swift-KV.git", from: "0.1.0")
// target dependency:
.product(name: "KV", package: "Swift-KV")
```

Until 1.0, a new minor version can change the API; see the [changelog](CHANGELOG.md).
The open range lets packages that share KV resolve together; `Package.resolved` keeps an app on
the version it was tested with.
Swift tools 6.4, Swift 6 language mode, library product and module KV.
Declared macOS 15 / iOS 18 floors; the tests run on macOS 27 and in the iOS 27.2
simulator, a small consumer also on macOS 15 and in the iOS 18.0 simulator. Nothing has run on a
physical iOS device yet. The core is
standard-library-only and the default package graph has no external dependencies.

- [Developer surface review](Documentation/DEVELOPER-SURFACE.md)
- [Native Swift authoring profile](Specification/KV-K0.1-Surface.md)
- [Proposed normative contract](Specification/KV-K0.md)
- [Architecture and persistence direction](Documentation/ARCHITECTURE.md)
- [DocC catalog](Sources/KV/KV.docc/KV.md)
- [Implementation roadmap](ROADMAP.md)
- [Workloads and memory](Documentation/WORKLOADS.md)
- [K3 API and distribution review](Documentation/K3-REVIEW.md)
- [Qualification evidence](Evidence/K01/README.md)

    swift test
    python3 -B Tools/qualify.py --output-dir .qualification/k01

Qualification pins Swift 6.4.2, strict compiler checks, dependency graph,
debug/optimized tests, actual external Linux consumer and DocC. To include
actual WASI witness, provide the matching installed SDK path with
--wasm-sdk-path. Apple SDKs, the JSON and SQLite adapters, CAS and sync are separate
gates.

## Related packages

- [Swift-KV-JSON](https://github.com/ThorFuchs/Swift-KV-JSON) reads and writes maps as versioned
  JSON documents. The copy in [Adapters/KVJSON](Adapters/KVJSON/README.md) is frozen and only
  kept as evidence; use the package.
- [Swift-KV-SQLite](https://github.com/ThorFuchs/Swift-KV-SQLite) stores maps with JSON values in a
  SQLite database that the application owns.

Both are experimental and have no tagged version yet. KV itself depends on neither.
