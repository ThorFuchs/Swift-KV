# Changelog

Until 1.0, a new minor version (0.2.0) can change the API. Patch versions (0.1.1) don't.

## Unreleased

- A [website](https://thorfuchs.github.io/Swift-KV/) with examples, guides and the API reference.
  Each release updates it.

## 0.1.0

The first tagged version. The API is the one that Swift-KV-JSON and Swift-KV-SQLite already use.

- `KVKey`: a key that is compared by its exact UTF-8 bytes, without normalization or case folding.
- `KVMap`: a finite map with explicit `insert`, `replace`, `put` and `remove`, a limit on entries
  and key length, and an order by UTF-8 bytes on request.
- `KVLookup`: tells a missing key from a key whose value is `nil`.
- `KVError`: typed errors that never contain a key or a value.
- Hashing reads a key eight bytes at a time, and `replace` and `put` look an existing key up once.
  See [Workloads](Documentation/WORKLOADS.md).

Before 1.0, `KVError` may become open to new cases. A `switch` over it then needs
`@unknown default`. See the [API review](Documentation/K3-REVIEW.md).
