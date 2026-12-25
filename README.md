# Swift-KV

Exact key-value mapping for Swift. A small storage-independent semantic layer,
not a new database, JSON parser or filesystem. Experimental K0.1 candidate.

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

Swift tools 6.4, Swift 6 language mode, library product and module KV.
Declared macOS 15 / iOS 18 floors; tested on macOS 27 and the iOS 27.2
simulator, not yet on the oldest declared systems. The core is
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
gates. No stable API or release is implied by K0.1.

## Next

The experimental [KVJSON adapter](Adapters/KVJSON/README.md) is a separately
resolved Swift package using exact Swift-JSON 1.13.0. See the [versioned exchange
contract](Specification/KV-K1-JSON.md) and [K1 handoff](Handoff/K1-JSON-Adapter.md).
The root product remains dependency-free. No stable distribution or persistence
contract is implied.

The experimental [KVSQLite adapter](https://github.com/ThorFuchs/Swift-KV-SQLite) stores maps with
Swift-JSON values in a SQLite database that the application owns. It has its own
repository and [storage profile](https://github.com/ThorFuchs/Swift-KV-SQLite/blob/main/Specification/KV-K2-SQLite.md).

K1-R2: [API review and distribution/Apple qualification gates](Documentation/K1-R2-REVIEW.md). Standalone remote distribution now [PASS at an exact candidate revision](https://github.com/ThorFuchs/Swift-KV-JSON/blob/47a84dec50cb27b701a5f03436781b9c59b51e1a/Evidence/K1-R2/remote-qualification.json); actual [macOS](Evidence/K1/R2/apple-macos.json) and [iOS simulator](Evidence/K1/R2/apple-ios.json) evidence is recorded. K2 started on 2026-12-23.

**Standalone KVJSON candidate:** [Swift-KV-JSON](https://github.com/ThorFuchs/Swift-KV-JSON/pull/1) is the owner-provisioned successor package root. The nested adapter on this draft branch is frozen qualification provenance; do not evolve it as a second implementation. The core product and dependency graph remain independent.
