# Persistence and concurrency boundary

Keep generic values and exact key semantics independent of any database.

KVMap stores associations in memory; copies have independent association
structure, not deep copies of reference-typed values. Sendable is conditional
on the value type. There is no concurrent shared mutation or transaction API.

The JSON codec and the SQLite store are separate packages, Swift-KV-JSON and
Swift-KV-SQLite. They preserve key bytes, value presence, null and resource
limits. A persistent JSON null is a present value, not an
absent row or SQL NULL. Native transaction policies, authorization, schema,
durability, revision tracking and synchronization are separate contracts.
The K0 core has no storage engine or codec dependency.
