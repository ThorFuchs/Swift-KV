# Swift-KV — exact finite mapping
Project Editor's Draft K0 · 16 December 2026 · experimental, not API stability or an external standard.

The normative key words MUST and MUST NOT describe this project's proposed
contract. No universal KV standard, JSON object conformance, database or
filesystem semantics are implied. Numbered rules are stable reference IDs for
the first contract iteration.

## 1. Model and identity

**KV-K01** A mapping MUST consist of a finite set of associations from valid
keys to values of one generic Swift value type. Exactly one association may
exist per key. A key MUST address an entire value; no nested JSON navigation,
numeric coercion, path interpretation or implicit prefix relation.

**KV-K02** A key MUST be a nonempty valid UTF-8 encoded Unicode string without
U+0000. The byte initializer MUST reject malformed UTF-8 rather than inserting
replacement characters. No implicit normalization, case folding, whitespace
trimming or path canonicalization is permitted. Strings that differ by bytes
are distinct keys, including NFC/NFD spellings and numeric-looking strings.

**KV-K03** Equality and hashing MUST use exact encoded bytes. Swift String
comparison or collation MUST NOT determine key identity. Hash values are
process-local implementation details, never portable IDs. An implementation
MUST retain the exact accepted byte sequence.

**KV-K04** The mapping has no intrinsic iteration order. Explicit deterministic
enumeration MUST order keys lexicographically by unsigned UTF-8 bytes, shorter
prefix first. Neither input insertion order nor Dictionary hash iteration
order is a portable serialization order.

## 2. Presence and mutation

**KV-M01** Lookup MUST distinguish missing from present(value). A value that
is Swift optional nil, JSON null or an empty string/blob MUST NOT implicitly
remove the association. Null keys are not in the key domain.

**KV-M02** Mutations MUST use explicit operations. Given a valid key admitted
by the profile:

| Operation | Existing key | Missing key |
| --- | --- | --- |
| lookup | present(previous) | missing |
| contains | true | false |
| insert(value) | duplicateKey; unchanged | insert or capacity failure |
| replace(value) | replace; return previous Value | missingKey; unchanged |
| put(value) | replace; return present(previous) | insert; return missing, or capacity failure |
| remove | remove; return present(previous) | no-op; return missing |

**KV-M03** A failed single operation MUST NOT change the mapping. A finite
sequence import MUST reject duplicate keys, including duplicates of nil-valued
associations; failed construction MUST NOT publish a partial mapping. K0 defines
only construction/import, not a mutable multi-key transaction protocol.

**KV-M04** Swift map copies MUST have independent association structure under
subsequent mutations, following ordinary value semantics. No deep-copy or
thread safety of reference-typed values is guaranteed. Sendable conformance
MUST be conditional on the values being Sendable. Simultaneous mutation of one
shared variable is outside this value contract.

## 3. Resource profile and diagnostics

**KV-L01** K0 hard key admission ceiling is 4,096 UTF-8 bytes, measured before
allocating owned bytes from a String. The provisional default map profile is
100,000 distinct associations, key ceiling 4,096 bytes. A custom profile MUST
have a nonnegative entry limit and positive key limit at most the construction
ceiling. Zero-entry maps are valid. There is no generic value byte ceiling:
the size and lifetime of generic values and caller code/sequence execution
remain the caller's responsibility. The two limits are candidate implementation
defaults, not universal KV constraints.

**KV-L02** Key validation order: nonempty, length, strict UTF-8 (byte input),
NUL. For insert/replace/put, map key length is checked before presence and
capacity; duplicate insertion diagnoses even if full, and replacement or
upsert of a present key consumes no additional entry capacity. Lookup/removal
of a globally valid key outside the map's narrower key limit is simply missing.
Typed diagnostics MUST NOT contain key or value payloads. An import fails at
the first invalid/duplicate/excess association. No truncation or silent winner.

## 4. Persistence boundary

**KV-P01** This K0 profile stores no persistent bytes. A value's generic Swift
representation is not an implicit codec, JSON, or SQL value. A persistence
adapter MUST declare a codec, size/profile limits and query/transaction policy,
preserve key bytes and absence/presence across round trips, reject unsupported
value conversions, and keep storage backend errors distinct from mapping
violations. Exact persisted JSON null cannot be represented as SQL NULL or
as an absent row. CAS, revisions, sync, transactions, durability and provider
availability require separate qualified profiles.

## 5. Conformance references (informative)

| Rules | Primary witnesses |
| --- | --- |
| KV-K01, KV-K02, KV-K03 | [KeyTests](../Tests/KVTests/KeyTests.swift), [portable byte vectors](../Tests/KVTests/Fixtures/key-vectors.json) |
| KV-K04 | unsignedByteOrderingAndPrefixes, exactKeysRetainSeparateAssociations |
| KV-M01, KV-M02 | explicitMutationContract, presenceIsIndependentOfOptionalValue |
| KV-M03 | duplicateImportsDoNotProduceAMap, capacityAndKeyProfileAreCheckedBeforeMutation |
| KV-M04 | valueSemanticsAndConditionalSendability |
| KV-L01, KV-L02 | keyBoundsAreUTF8Bytes, portableByteVectors, capacityAndKeyProfileAreCheckedBeforeMutation |
| KV-P01 | empty root dependency graph, external consumer witness; persistence not yet admitted |

See [source tests](../Tests/KVTests/MapTests.swift),
[external consumer](../Tools/ConsumerWitness/Sources/KVConsumerWitness/main.swift)
and [qualification evidence](../Evidence/K0/README.md).
