# Swift-KV roadmap

| Wave | Deliverable | Admission |
| --- | --- | --- |
| K0 | Byte-exact key, lookup and finite generic map, portable key corpus, docs and external consumer | Candidate, explicit limits/provisional surface |
| K0.1 | Native developer surface; read-only subscripts, validating textual shorthands, negative compilation and builder comparison | Candidate additive profile, no public builder |
| K1 | [Spec/API review, reference fixtures, optional KVJSON versioned codec/exchange](Handoff/K1-JSON-Adapter.md) | R0/R1 native candidate; exact released Swift-JSON; independent package and receipt; R2 API review/local Git-SCM topology PASS; [Apple and remote distribution HOLD](Documentation/K1-R2-REVIEW.md) |
| K2 | Optional KVSQLite transaction adapter | HOLD until K1-R2 admission. Scoped BLOB keys, exact portable JSON payload, unique constraints, typed failure, native tests and rollback, no shipping core dependency changes |
| K3 | Platform, performance, distribution and API review | macOS/iOS SDK/floors/runtime, Linux/WASI retest, representative actual workloads, optional graph and stable API review |
| Later | CAS/revisions, persistent batch APIs, streaming enumeration, sync | Only on explicit requirements and separate atomicity/capability contracts |

No distinct database engine, global KV namespace, hierarchical key semantics,
automatically persisted generic values, or release commitment.

K0 and K0.1 are source-qualified candidates; the public bootstrap preserves the
K0.1 receipt. K1-R0/R1 adds the optional codec candidate and explicit exchange profile.
No SQLite persistence adapter or stable release is admitted.
