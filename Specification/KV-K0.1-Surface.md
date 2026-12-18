# KV-K0.1 — native Swift authoring profile

Project Editor's Draft · 16 December 2026 · API candidate, not frozen.

This is an additive Swift authoring profile for [KV-K0](KV-K0.md). It MUST NOT
change key identity, the presence model, mutation semantics, ordering, limits or
persistence. Core values and operations remain the sole semantic authority.

**KV-S01** A read-only subscript accepting KVKey MUST be equivalent to lookup.
It MUST return KVLookup<Value>, not Value?, and MUST NOT provide a setter.

**KV-S02** Textual shorthand MUST construct a valid KVKey from the original
String UTF-8 bytes before delegating to the matching validated-key operation.
Textual lookup, contains, read subscript, insert, replace, put and remove
MUST throw KVError on invalid keys, including empty and NUL keys. Valid missing
keys MUST retain the missing semantics specified by KV-K0; a malformed key
MUST NOT be silently interpreted as missing. For a globally valid key outside
the map profile's narrower key limit, the existing KV-K0 rules apply.

**KV-S03** A textual entry initializer MUST validate via KVKey and produce the
same KVEntry as its validated-key counterpart. Sequence import still rejects
duplicate exact keys, including nil-valued associations; failed construction
MUST NOT expose a partial map.

**KV-S04** The initial Swift profile MUST NOT offer mutable subscript,
ExpressibleByStringLiteral for KVKey, ExpressibleByDictionaryLiteral for KVMap,
implicit optional-as-remove, or implicit value conversion. Generic value type
is fixed per map. User-defined types and optional values are admitted generically.

**KV-S05** Experimental authoring transformations, such as a Result Builder,
MUST be evaluated against the reference sequence import and MUST NOT alter
duplicate or absence handling. They are not admitted as public API by K0.1.
There is no general statement AST, query language, transaction plan or engine
execution surface in this profile.

| Rule | Witness |
| --- | --- |
| KV-S01, S02 | SurfaceTests textualAndValidatedKeySurfacesAgree, textualSurfaceDoesNotBypassValidation, typedThrowsAtTextBoundary |
| KV-S03 | declarativeEntryImportPreservesExactKeys |
| KV-S04 | Tools/SurfaceNegative compile rejection corpus |
| KV-S05 | Experiments/Surface consumer-only builder witness |

See [developer surface review](../Documentation/DEVELOPER-SURFACE.md).
