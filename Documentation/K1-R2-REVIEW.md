# K1-R2 — Product qualification and public API review

2026-12-18 · candidate review only · no API/ABI freeze, release, merge, or tag.

## Decision record

| Gate | Disposition |
| --- | --- |
| R2-A public API and semantic review | PASS within the existing K1 candidate contract; no source-level API change |
| R2-B distribution topology | PASS via independently resolved disposable Git SCM package repositories, real HTTPS core proof, and standalone-root hybrid tests |
| R2-B true remote KVJSON distribution | PASS at an exact revision of [Swift-KV-JSON](https://github.com/ThorFuchs/Swift-KV-JSON/blob/47a84dec50cb27b701a5f03436781b9c59b51e1a/Evidence/K1-R2/remote-qualification.json) |
| R2-C Apple SDK/runtime | PASS on macOS 27.0.1 and the iOS 27.2 simulator with Swift 6.4.2; see the closure checklist |
| K1 admission / K2 | The owner started K2 on 2026-12-23; no API freeze or release |

Baseline: published R1 commit `468458449d6f92bfd7fec24d10967b7883878571`;
tree `b8088662187c1c8b5ef7883bbb30e64d1a12ff77`.
Swift-JSON 1.13.0 peeled revision `7ee839c95df0f92c93d22e9e26e04f82fd29e83f`.
The original R1 receipt remains historical, not a claim about edited docs.

## API review

| Boundary | Review conclusion |
| --- | --- |
| Core | KVKey/KVMap/KVLookup/KVLimits remain unchanged; no adapter dependency in the root |
| Codec | Retain immutable Sendable KVJSONCodec and existing factory/configuration; no mutable global state |
| Value type | KVMap<JSON> deliberately concrete; no implicit generic Codable, binary64 or Dictionary conversion |
| Input/output | Explicit UTF-8 bytes / Swift String overloads; returned [UInt8] is a complete materialized document |
| Failure | Retain typed throws(KVJSONError), explicit stable stage/index, original bounded JSONFailure and mapping violation; no rejected key/value content |
| Presence and identity | Read exact Unicode UTF-8, no implicit normalization/case folding; reject decoded-byte duplicates, including present null |
| Resource ownership | Map limits and per-operation JSON meters independent; staging allocation and sort outside a single cumulative meter |
| API evolution | Stage and error enums are explicit source contracts, not @frozen ABI or forward-compatible promises; upstream JSON/JSONFailure are deliberate dependencies |
| Versioning | Fixed closed swift-kv/1 marker; unknown fields/versions fail; no silent upgrade or generic migration framework |

Public symbol inventory (32 public declarations as recorded
by the Swift 6.4.2 symbol extractor with synthesized members skipped)
compared against R1 declarations: zero additions, removals or signature changes.
The [inventory](../Evidence/K1/R2/public-api.json) is a source-review witness,
not a compiler-independent ABI format.

The independent [consumer](../Tools/K1R2/Consumer.swift) executes typed function
assignments for all three codec operations, Sendable checks, independently
authored exact golden bytes, UTF-8 identity and presence, insertion-order
permutations, duplicate rejection and directional quotas. Negative compiler
witnesses reject KVMap<String>, a missing try and mutable codec limits, checking
the intentional diagnostic, not merely a nonzero exit or missing module.
All read/encode failures in these witnesses leave the source map unchanged.

### Normative clarification

Association equality, not map limits or lexical input, is the round-trip
contract. A successful export need not be a permitted input under independently
configured inputBytes; a successful import need not fit outputBytes. Both
directions must admit the operation. Tests witness both asymmetric policies.
We clarified J03/J06 and DocC; no production API or wire algorithm changed.

## Distribution — observed blocker and proposed resolution

SwiftPM dependencies use the manifest at the selected source-control package root.
The root package is intentionally KV-only. A Git SCM consumer of that root asking
for KVJSON fails with the diagnostic:

    product 'KVJSON' required by package 'negative-package' target 'Probe' not found in package 'Swift-KV'

The actual failure is in the recorded log; additionally a fresh HTTPS consumer
of the published R1 commit executed the KV product in optimized Release and an
independent fresh HTTPS consumer rejected KVJSON by name. Both actual checkout
revisions and the R1 source tree were checked with dependency caching disabled.
The package root is not the remote adapter. Do not solve it by adding Swift-JSON to the core manifest, embedding
another parser or making a duplicate public module. A conditional manifest
selected by environment variable is not an interoperable dependency contract.

Recommended: owner provisions `ThorFuchs/Swift-KV-JSON`, with the standalone
root product/module `KVJSON`, and dependencies on the exact candidate KV core
revision and exact Swift-JSON 1.13.0. Preserve original codec, tests, license,
specification and DocC provenance. The two Swift packages are opt-in at their
own package roots, rather than one mandatory resolution graph.

A disposable local Git repository modeled this standalone root, with the
unmodified R1 codec and separate SCM dependencies (no path dependencies).
The optimized independent consumer declared all three products and executed
successfully; all actual checkouts matched their requested revisions. This
proves structural feasibility. Beyond that local mirror test, the proposed
[standalone manifest](../Tools/K1R2/StandalonePackage.swift.txt) was used exactly
as a disposable package root with **actual HTTPS dependencies** on the
published KV R1 commit and Swift-JSON 1.13.0. Strict Debug and Release tests
were 16/16 each, followed by a fresh release consumer using the local Git SCM
adapter and real HTTPS core/JSON URLs with dependency caching disabled. All
resolved and actual checkout revisions matched. No new remote repository or
tag was created; standalone HTTPS publication and semantic-versioned
distribution remain unqualified.
Before publication select an authorized stable or pre-release core requirement;
candidate revision pins may be used for pre-release qualification, not a
claim of stable version-based dependency resolution. One canonical maintained
source after handoff: do not leave two diverging production copies.

Replay:
```sh
python3 -B Tools/K1R2/distribution.py \
  --json-repository /path/to/verified/Swift-JSON-1.13.0 \
  --source-revision <local-R1-commit-with-exact-published-tree> \
  --output-dir .qualification/k1/r2-distribution-new
```

Replay the actual remote core and hybrid standalone tests using fresh output
directories (TLS certificate trust must be configured by the host):
```sh
bash Tools/K1R2/remote-core.sh .qualification/k1/r2-remote-new
bash Tools/K1R2/standalone-hybrid.sh .qualification/k1/r2-hybrid-new
```

Actual GitHub core and JSON fetch succeeded; newly provisioned adapter
repository resolution is the remaining transport sign-off gate. No local
SCM receipt substitutes for a real adapter HTTPS fetch.

## Apple lane

[Workflow](../.github/workflows/k1-r2-apple.yml) on the standard Apple Silicon
Xcode 27 hosted image; select Xcode 27.2 explicitly (first runner default provided
Swift 6.4.0, resulting in a witnessed HOLD). Read-only contents permission and
exact selected Swift 6.4.2 required. First observed macOS preflight: [run 50379547666](https://github.com/ThorFuchs/Swift-KV/actions/runs/50379547666),
macOS 27.0.1 arm64, Apple Swift 6.4 (swiftlang-6.4.0.34.1); HOLD before any
build/test. [Swift 6.4.2 release announcement](https://forums.swift.org/t/announcing-swift-6-4-2/90337)
identifies Xcode 27.2; the [runner image inventory](https://github.com/actions/runner-images/blob/main/images/macos/xcode-27-arm64-Readme.md)
lists that installation. Corrected [run 50380749592](https://github.com/ThorFuchs/Swift-KV/actions/runs/50380749592)
is separately tracked. The runner must report Darwin arm64, actual compiler/Xcode,
macOS and SDK versions, source commit/tree, and all test counts.

* macOS: core and adapter strict debug/release, actual checked-out JSON pin,
  optimized independent consumer.
* iOS: actual available iPhone simulator runtime; strict debug/release tests
  on both packages, verify exact xcresult counts, then generic iOS Release
  device-SDK builds at deployment target 18.0 (not device execution).
* No Apple platform inference from Linux or WASI. Minimum macOS 15/iOS 18
  runtime behavior requires those actual runtimes if not observed by this lane.

Equivalent replay on an Apple Silicon Mac with selected Xcode:
```sh
xcrun swift --version
xcodebuild -version
python3 -B Tools/K1R2/apple.py --lane macos --output-dir .qualification/k1/r2-macos
python3 -B Tools/K1R2/apple.py --lane ios --output-dir .qualification/k1/r2-ios
```

Use a clean checkout of the exact candidate. Keep raw logs private or in
short-lived CI artifacts. Return receipts and logs; no PASS from a queued job
or a selected runner label. If Xcode, simulator, SDK or exact compiler cannot
be obtained, report HOLD and preserve diagnostics. Do not switch toolchains
silently. A failing actual build/test is FAIL and needs diagnosis.

## Closure checklist

- [x] Linux regression, native and WASI consumer, DocC, public API inventory
- [x] Git-SCM core consumer and expected nested-product rejection
- [x] Separate-root disposable Git-SCM adapter consumer and negative API witnesses
- [x] Published KV remote positive/negative consumers and hybrid standalone root with real remote core/JSON pins (16/16 Debug/Release and consumer)
- [x] Owner provisions independent remote package root and authorizes distribution topology
- [x] Exact remote SwiftPM resolve/build/run in clean checkout, graph and actual pin evidence
- [x] Actual macOS and iOS lane receipts: [macOS 27.0.1](../Evidence/K1/R2/apple-macos.json) and
  [iOS 27.2 simulator](../Evidence/K1/R2/apple-ios.json) PASS at `70e30cafb700dc6928150a210dfd54de560dfd15`
  ([run 51348244899](https://github.com/ThorFuchs/Swift-KV/actions/runs/51348244899)). Earlier failures were
  harness defects. macOS 15, iOS 18 and physical devices were not observed at runtime.
- [ ] Owner review of final documented experimental API/release scope
- [x] Owner's decision to start K2 (2026-12-23)
