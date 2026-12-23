# Working on Swift-KV

Read Specification/KV-K0.md, Specification/KV-K0.1-Surface.md, Documentation/ARCHITECTURE.md, Documentation/DEVELOPER-SURFACE.md and ROADMAP.md. For K1, read Handoff/K1-JSON-Adapter.md. For K2, read Specification/KV-K2-SQLite.md and run Tools/K2/qualify.py.
The API and limits are experimental. Keep the KV module standard-library-only,
zero external dependencies, strict Swift 6.4.2 concurrency and memory safety.
Never use Swift String equality for key identity, lossy UTF-8 decoding,
implicit normalization or case folding, silent duplicate overwrite, or
optional/subscript deletion semantics. Persisted codecs are explicit adapters,
not a dependency of KV. Use conditional Sendable; do not assume deep copy or
thread-safe shared mutation. No unsafe API, unchecked Sendable or unsafe
manifest flags.

Use actual strict debug/release tests, portable byte vectors, zero dependency
graph, executable external consumer, DocC with warning-as-error and explicit
per-platform evidence. No native platform inference or fake provider test.
Fixture/schema mutations and integrations use disposable data only. Update the
normative contract and docs/tests together. Keep raw builds/logs out of Git;
commit compact source-hashed receipts. No merge/release/visibility changes or
shipping consumer repository changes without owner authorization.
