# K1 — JSON exchange and codec feasibility

**Historical kickoff brief.** The owner-provisioned standalone successor is [Swift-KV-JSON PR #1](https://github.com/ThorFuchs/Swift-KV-JSON/pull/1); source/test/DocC migration is byte-identical. Treat this nested adapter as frozen qualification provenance, not another maintained implementation. See the [R2 qualification and API review](../Documentation/K1-R2-REVIEW.md) for current gate status. R0/R1 were subsequently implemented as the
experimental [KVJSON adapter](../Adapters/KVJSON/README.md). The actual
[wire profile](../Specification/KV-K1-JSON.md) and
[R1 receipt](../Evidence/K1/R1/README.md) govern observed scope. No stable wire
format, released standalone adapter or Apple runtime qualification is implied.
**Baseline:** exact K0.1 source-bound candidate in this repository. Read
`AGENTS.md`, the [semantic contract](../Specification/KV-K0.md),
[authoring profile](../Specification/KV-K0.1-Surface.md), and
[qualification receipt](../Evidence/K01/qualification.json).

## Objective

Provide an explicit, versioned exchange codec between `KVMap<JSON>` and
Swift-JSON. Preserve the exact KV key domain, presence, value semantics and core
dependency graph. Do not invent a JSON parser or add persistence, typed registry,
SQL, async store or sync semantics to the core.

## Dependency and source review (2026-12-18)

The initial feasibility pin is Swift-JSON **1.13.0**, annotated tag
`c8681c9c151e2027bf189a3de69cfaeb7187ee85`, peeled commit
`7ee839c95df0f92c93d22e9e26e04f82fd29e83f`.
Use the released `JSON` product only. The pin is a reviewed source candidate,
not a successfully resolved or compiled dependency of KV yet. Record actual
resolved revision and stop on mismatch.

- [JSON enum](https://github.com/ThorFuchs/Swift-JSON/blob/7ee839c95df0f92c93d22e9e26e04f82fd29e83f/Sources/JSON/Value/JSON.swift): strings compare exact decoded UTF-8 bytes; heterogeneous JSON values are representable.
- [JSONObject](https://github.com/ThorFuchs/Swift-JSON/blob/7ee839c95df0f92c93d22e9e26e04f82fd29e83f/Sources/JSON/Value/JSONObject.swift): exact decoded-scalar lookup, duplicate-aware construction.
- [JSONParser](https://github.com/ThorFuchs/Swift-JSON/blob/7ee839c95df0f92c93d22e9e26e04f82fd29e83f/Sources/JSON/Codec/JSONParser.swift): strict UTF-8, duplicate-key rejection, single document, bounded parsing options.
- [JSONWriter](https://github.com/ThorFuchs/Swift-JSON/blob/7ee839c95df0f92c93d22e9e26e04f82fd29e83f/Sources/JSON/Codec/JSONWriter.swift): strict JSON and exact decimals; inspect deterministic writing options.
- [JSONNumber](https://github.com/ThorFuchs/Swift-JSON/blob/7ee839c95df0f92c93d22e9e26e04f82fd29e83f/Sources/JSON/Number/JSONNumber.swift): normalized mathematical equality with original lexeme metadata. Do not promise original spelling preservation.
- [JSONCanonicalWriter](https://github.com/ThorFuchs/Swift-JSON/blob/7ee839c95df0f92c93d22e9e26e04f82fd29e83f/Sources/JSON/Codec/JSONCanonicalWriter.swift): RFC 8785 has a different number admission policy/order; do not silently use its rounding option or claim JCS for KV exchange.

Read actual pinned source and relevant tests before implementing any call.
Do not update Swift-JSON or Swift-SQLite to fit the codec.

## Package decision

Candidate location `Adapters/KVJSON/Package.swift` (independently resolved
SwiftPM package within this repository). For repo-local development, reference
root KV by relative package path; exact Swift-JSON release dependency. Verify
external consumption and resolution; a standalone distribution decision is
deferred until stable public releases can be selected. Keep root manifest
unchanged; its explicit resolved graph must still have zero external dependencies.
Do not add SwiftSyntax, Foundation Codable bridges, a macro or new parser
as a mandatory root dependency.

## Candidate wire model

A versioned sequence of associations, not a JSON object with user keys.

```json
{
  "format": "swift-kv/1",
  "entries": [
    ["A", 1],
    ["e\u0301", null],
    ["é", {"enabled": true}]
  ]
}
```

This shape and marker are a proposal to qualify, not a frozen contract.

- Encode sorted association snapshots in unsigned UTF-8 key order; strict JSON
  writer with explicit deterministic option and exact-number semantics.
- Decode exactly one object with the required format and entries fields.
  Reject unknown version, malformed envelope, wrong tuple arity, non-string
  keys, absent values, invalid KV keys, and exact-byte duplicate keys. Consider
  rejecting unknown envelope members in this initial closed profile.
- Accept arbitrary entry order as an import convenience only if explicitly
  specified; emit deterministic order on export. Reject duplicate keys
  independently of their order and the value associated with them.
- JSON null represents an existing association, not deletion or absence.
  Decode every key through KVKey, with no Unicode normalization or folding.
- Preserve semantic JSON values including exact decimals, large integers,
  nested JSON null and exact decoded Unicode. JSON lexical spellings, original
  escaping, whitespace, and original object-member order are not an automatic
  preservation guarantee. Decide/document the equality contract and expose no
  cryptographic canonicality claim.
- Apply JSONLimits and KVLimits independently; define envelope/input/output
  byte bounds and value depth/complexity policy. No promise of streaming or
  bounded total RAM from map capacity alone. Fail before publishing a partial
  map. Treat errors as domain-specific and do not silently suppress failures.

## Execution

1. **K1-R0:** pin dependency, inspect exact parser/writer/limits and test
   UTF-8 key, null, exact number and malformed-input witnesses directly.
   Decide wire contract and error model; establish reference fixtures first.
2. **K1-R1:** implement minimal explicit encode/decode API using concrete
   values and the actual pinned JSON APIs. Prove independent adapter graph
   and unchanged root product/graph. Add DocC and spec rule IDs.
3. **K1-R2:** qualify strict Debug/Release, fixture differential tests, invalid
   input/limits, external native and WASI consumers, Apple build lanes where
   available. Record exact source/version/digests, test results and exclusions.

## Acceptance matrix

| Witness | Required behavior |
| --- | --- |
| Empty map | Exact round-trip; no implicit defaults |
| Case, NFC vs NFD, escaped vs literal key spelling | Byte distinction; escaped-equivalent duplicates fail |
| Present null, empty string, zero, false | Distinct from missing and from each other |
| Arrays, nested objects, arbitrary exact JSON numbers | Semantic value round-trip without binary64 coercion |
| Stable order | Same exported bytes for same admitted semantic map and declared writer options; test permutations |
| Invalid UTF-8 / unpaired surrogates / duplicate envelope members | Reject through pinned parser |
| Empty / NUL / oversized KV key; duplicate entries incl. null | Reject through adapter/KV contract |
| Wrong format, fields, tuple arity, key type | Typed errors; no partial map |
| Input/output, depth, entry and key limits | Explicit failure; no overflow/truncation |
| Core graph | Zero external dependencies with unchanged default root manifest |
| Independent adapter consumer | Actual execution and receipts, not only compile |
| DocC | Warning-free and executed examples |
| API/ownership review | No implicit Codable contract, unsafe escape, database or release claim |

## Stop conditions and return

If the exact dependency, toolchain or SDK cannot be obtained, return HOLD.
If deterministic export conflicts with exact numeric semantics, do not round;
record the counterexample and propose an explicit profile. If the nested
package cannot be externally consumed without changing the root graph, stop
and propose a separate adapter repository. Do not make any releases, tags,
merges, private-data commits, or changes to other packages.

Return the exact branch/HEAD, selected source and dependency revisions, tests,
graph/consumer/DocC evidence, residual limits and explicit PASS/FAIL/HOLD.
