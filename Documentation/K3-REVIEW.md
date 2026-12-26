# K3: API and distribution review

2026-12-25. A review with a recommendation. It freezes no API, and nothing is released or
tagged by it. Issue: #3.

## What was reviewed

The public surface of `KV` (54 symbols, unchanged since K0.1), its specification and DocC,
and the code that uses it today:
[Swift-KV-JSON](https://github.com/ThorFuchs/Swift-KV-JSON),
[Swift-KV-SQLite](https://github.com/ThorFuchs/Swift-KV-SQLite) and the
[integrated consumer](https://github.com/ThorFuchs/Swift-SQLite/tree/main/Experiments/IntegratedConsumer)
in Swift-SQLite. No application outside these projects uses it yet.

## Fits as it is

| Area | Finding |
| --- | --- |
| Keys | Both adapters keep keys byte-exact with `KVKey(_:)`, `KVKey(utf8:)` and `utf8` alone. Neither needs another way in. |
| Presence | `KVLookup` carries a stored JSON null through both adapters without a special case. |
| Limits | Both adapters take a `KVLimits` and pass its violations on as `KVError`. Neither needed a different default. |
| Value types and sendability | `KVMap`, `KVLookup` and `KVEntry` are `Sendable` exactly when the value is. No unchecked conformance and no unsafe code. |
| Diagnostics | `KVError` never contains a key or a value. |

## Decide before a stable version

These can't change later without breaking source code that uses the package.

1. **Can `KVError` gain cases?** Today it can't: code outside the package may switch over it
   without a default, so a new case stops that code from compiling. Swift 6.4.2 accepts
   `@nonexhaustive` on the enum. Consumers then need `@unknown default`, and new cases stay
   possible. Adding the attribute is itself a breaking change, so it belongs before 1.0.
   Recommendation: add it to `KVError`, not to `KVLookup`, whose two cases are the whole
   idea of the type.
2. **Are the default limits part of the promise?** 100,000 entries and 4,096 key bytes are called
   provisional everywhere. Raising a limit later is compatible, lowering one isn't.
   Recommendation: keep both values and drop "provisional" with 1.0.

## Can wait

All of these only add something, so they need no decision now:

- Printing a `KVKey` or `KVMap` shows the stored bytes and values through Swift's default
  description. A shorter description would read better, and until then a map with secrets
  shouldn't be logged.
- `KVMap` has no `Equatable` conformance. Tests compare `entriesInUTF8Order()`.
- Every enumeration sorts. An unordered one would save time where the order doesn't matter,
  but no consumer has asked for it.

## Distribution

Since this review, 0.1.0 was released and both adapters depend on it with a version range. The
text below is the state before that.

None of the three packages has a tag. Both adapters pin the same exact Swift-KV revision,
because SwiftPM can't put two revisions into one graph. An app that uses both adapters works
only while their pins move together, and it can't take a fix in the core on its own.

Recommendation: a first tag `0.1.0` for Swift-KV, then the adapters with a version
requirement on it. A 0.x version allows the changes above and ends the pinned revisions.
1.0 should wait for the two decisions above and for at least one application that uses the
package.

## Still open for K3

- A run on a physical iOS device

The Apple runs of the released sources and the runs on macOS 15 and iOS 18.0 are recorded in
[Evidence/K3](../Evidence/K3/README.md).

The API freeze for 1.0 is the owner's decision.
