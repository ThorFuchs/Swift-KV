# Architecture — K0

Swift-KV is the logical key-value mapping idiom, not a new database engine.
The project defines a portable mapping model: byte-exact identifiers,
whole-value addressing, explicit presence and mutations, no internal ordering
or implicit codec. See [the language contract](../Specification/KV-K0.md).

## Boundaries

| Layer | Responsibility |
| --- | --- |
| KV | Key identity and validation, finite generic value mapping, explicit deterministic enumeration |
| KVJSON (candidate) | Exact Swift-JSON value representation and versioned exchange/codec |
| KVSQLite (candidate) | SQLite schema/association mapping and existing transaction-bound execution |
| Application | Namespace/map identity, retention, authorization, revision and sync policies |

The only K0 product is KV. It is standard-library-only Swift 6.4 with no
Foundation, SQLite, Swift-JSON, macro, async runtime, service, C/Rust or external
package dependency. Foundation is used in native tests to read fixture JSON,
not in the module. No dependency in the opposite direction: Swift-SQLite does
not need to import KV; Swift-JSON is the JSON semantic authority.

## Design choices

- KVKey retains immutable valid UTF-8 bytes, uses byte hashing/equality,
  and has explicit byte-lexicographic Comparable. String is a view, not identity.
- KVMap<Value> is a thin ordinary Dictionary<KVKey, Value> wrapper. No
  automatic subscript assignment/deletion or ExpressibleByDictionaryLiteral
  path that silently collapses duplicates. No Collection conformance implying
  stable index iteration or semantic order.
- Presence is an enum, not Optional; Optional values may themselves be nil.
  KVEntry captures an association. Batch import rejects duplicate keys even if
  the first association contains nil. Conditional Sendable, not unchecked
  Sendable; association copies are not deep copies of arbitrary reference values.
- Only individual mutations and failable construction have defined failure
  atomicity; no CAS, shared mutable actor, transactional batch or async store.
- Default ceilings are provisional and intentionally configurable within the
  hard key ceiling. Generic values need application/codec-specific byte bounds.
  No claim of bounded total process RAM, time, or constant-time hashing.
- Explicit sorted snapshots allocate arrays and sort O(n log n) in the usual
  comparison model (each comparison depends on key lengths); no implicit
  sorted store or scalable range index. Design later streaming/paging with
  persistence, not by exposing storage internals. No KVMap equality policy yet
  (association vs resource profile and value equality require a decision).

## K1 and K2 persistence design hypotheses

These are the notes from before the adapters existed. The contracts are
[KV-K1](../Specification/KV-K1-JSON.md) and [KV-K2](https://github.com/ThorFuchs/Swift-KV-SQLite/blob/main/Specification/KV-K2-SQLite.md).

KVJSON is a separate adapter/package graph. Use a reviewed released Swift-JSON
version; actual latest observed release at kickoff is 1.13.0, not yet pinned or
tested here. Confirm its exact key/string representation, codec/serialization
contracts and numbers. Prefer a versioned **ordered sequence of associations**
(e.g. format marker and entries with key/value fields), rather than rely on JSON
object-member duplicate or normalization rules. Decode keys through KVKey,
reject duplicate exact bytes before accepting the map, verify NFC/NFD and
present JSON null, large exact numeric values, Unicode and malformed inputs.
Don't introduce an independent JSON parser. K0 does not standardize an on-wire
KV representation or claim this interchange format already exists.

KVSQLite is a separate optional consumer package. Use the already existing
SQLiteSwift public transaction and raw binding API; preserve its defaults
and zero-dependency core. First candidate table for one application-owned map
(illustrative SQL, not implemented):

    CREATE TABLE kv_entries (
        key BLOB NOT NULL PRIMARY KEY,
        payload TEXT NOT NULL
    ) STRICT, WITHOUT ROWID

For multiple maps explicitly scope keys with a separate stable map identity and
composite key; don't concatenate ambiguous strings. Key stored as BLOB, compare
bytes not text collation. Validate decoded key bytes at adapter boundaries;
engine constraints alone do not prove valid UTF-8. Payload is exact portable
JSON text for the first codec profile, not implicit SQLite JSONB conversion;
persist JSON null as text 'null', never SQL NULL. Use byte-preserving raw text
transport, explicit codec and measured limits. Empty/malformed/foreign stored
payloads need typed failures, not silent replacement. Decide physical table
identity, migration and maximum payload before implementation.

Insert uses uniqueness constraint / explicit native INSERT and duplicate error;
replace fails when not present; put uses explicit upsert (not a delete/reinsert
replacement algorithm); remove returns prior presence within the caller's
transaction. Transaction boundaries and authorization stay consumer-owned.
Multi-key batch and rollback tested with disposable native fixtures before
admission. Prefer established raw SQL API first; depend on Swift-SQL only if
its actual application use justifies optional authoring integration. No engine
or storage sidecar is included. Persistent pagination and range access are
future capability extensions, not inherent in a map.

## Development sequence

Qualify the core independently, then the optional JSON codec and SQLite adapter.
Keep unrelated storage models, database engine selection, distributed replication,
and application-specific policies outside the scope of this package.
