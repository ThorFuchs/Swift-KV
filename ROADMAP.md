# Swift-KV roadmap

| Wave | Deliverable | Admission |
| --- | --- | --- |
| K0 | Byte-exact key, lookup and finite generic map, portable key corpus, docs and external consumer | Candidate, explicit limits/provisional surface |
| K0.1 | Native developer surface; read-only subscripts, validating textual shorthands, negative compilation and builder comparison | Candidate additive profile, no public builder |
| K1 | [Spec/API review, reference fixtures, optional KVJSON versioned codec/exchange](Handoff/K1-JSON-Adapter.md) | Exact released Swift-JSON; no normalization/coercion, preserve null vs missing, codec/size failure |
| K2 | Optional KVSQLite transaction adapter | Scoped BLOB keys, exact portable JSON payload, unique constraints, typed failure, native tests and rollback, no shipping core dependency changes |
| K3 | Platform, performance, distribution and API review | macOS/iOS SDK/floors/runtime, Linux/WASI retest, representative actual workloads, optional graph and stable API review |
| Later | CAS/revisions, persistent batch APIs, streaming enumeration, sync | Only on explicit requirements and separate atomicity/capability contracts |

No distinct database engine, global KV namespace, hierarchical key semantics,
automatically persisted generic values, or release commitment.

K0 and K0.1 are source-qualified candidates; the public bootstrap preserves the
K0.1 receipt. K1 begins with source/pin review and fixture-driven adapter
feasibility. No persistence adapter or stable release is admitted.
