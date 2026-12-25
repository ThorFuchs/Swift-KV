# Swift-KV roadmap

| Wave | Deliverable | Admission |
| --- | --- | --- |
| K0 | Byte-exact key, lookup and finite generic map, portable key corpus, docs and external consumer | Candidate, explicit limits/provisional surface |
| K0.1 | Native developer surface; read-only subscripts, validating textual shorthands, negative compilation and builder comparison | Candidate additive profile, no public builder |
| K1 | [Spec/API review, reference fixtures, optional KVJSON versioned codec/exchange](Handoff/K1-JSON-Adapter.md) | R0/R1 native candidate; exact released Swift-JSON; independent package and receipt; R2 API review, local and [standalone remote HTTPS candidate PASS](https://github.com/ThorFuchs/Swift-KV-JSON/blob/47a84dec50cb27b701a5f03436781b9c59b51e1a/Evidence/K1-R2/remote-qualification.json); Apple qualification PASS ([macOS](Evidence/K1/R2/apple-macos.json), [iOS simulator](Evidence/K1/R2/apple-ios.json)); K1 admission is the owner's decision |
| K2 | [Optional KVSQLite adapter](https://github.com/ThorFuchs/Swift-KV-SQLite) with its [storage profile](https://github.com/ThorFuchs/Swift-KV-SQLite/blob/main/Specification/KV-K2-SQLite.md) | Experimental candidate in its own repository, with exact Swift-JSON 1.13.0 and Swift-SQLite 1.7.0; no release |
| K3 | [Workloads](Documentation/WORKLOADS.md), platform, performance, distribution and API review | macOS/iOS SDK/floors/runtime, Linux/WASI retest, representative actual workloads, optional graph and stable API review |
| Later | CAS/revisions, persistent batch APIs, streaming enumeration, sync | Only on explicit requirements and separate atomicity/capability contracts |

No distinct database engine, global KV namespace, hierarchical key semantics,
automatically persisted generic values, or release commitment.

K0 and K0.1 are source-qualified candidates; the public bootstrap preserves the
K0.1 receipt. K1-R0/R1 adds the optional codec candidate and explicit exchange profile.
K2 adds the SQLite adapter candidate. No stable release is admitted.
