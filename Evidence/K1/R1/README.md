# K1-R1 — native KVJSON qualification (2026-12-18)

**PASS** for the explicitly executed candidate lanes; no stable release or
SQLite, Apple SDK/runtime, production performance, global resource budget,
or standalone remote distribution admission.

| Lane | Result |
| --- | --- |
| Swift | 6.4.2 RELEASE, Linux x86_64 |
| Root KV Debug / Release | 14/14 and 14/14 |
| KVJSON Debug / Release | 16/16 and 16/16 (12 codec + 4 independent R0 tests) |
| Strict concurrency and memory-safety build, warnings as errors | PASS |
| Root default resolved dependency graph | 0 external dependencies |
| Adapter graph | local root KV + exact Swift-JSON 1.13.0; no further dependencies |
| Independent consumer, native Linux optimized | PASS |
| Independent consumer, actual WASI via WasmKit 0.3.1 | PASS |
| DocC | 32 public source/graph symbols, 35 rendered records, warnings-as-errors PASS |
| Executed DocC example | 1/1; byte-identical to consumer program |

[Machine receipt](qualification.json) binds 31 input files, 21 executed
steps and their log digests. Source and log digests were independently verified
after completion. The [R0 receipt](../R0/qualification.json) refers to the
earlier R0 checkpoint: its manifest was subsequently extended by R1 tests.
The original core sources/manifest/tests are unchanged relative to main
e702161; the new adapter is isolated. The annotated Swift-JSON tag resolved
to 7ee839c95df0f92c93d22e9e26e04f82fd29e83f, verified in three actual
SwiftPM checkouts (adapter, native consumer, WASI consumer).

Exact native toolchain archive SHA-256:
`2e9ebec040ad459dd89a6d093a02d8314939135104850fae4d5c0f174fb3ba8c`;
WASI SDK archive SHA-256:
`83baca83553f8c443cda7b84800912e6e709c3acd2e7ebf277794ca5836c0da5`.
Both match the previous qualified toolchain archive digests. The WASI consumer
was executed, not just cross-compiled; the full Swift Testing suite was
executed on Linux only. Apple lanes remain HOLD. No benchmark or hard
RSS/time claim. Raw machine-local logs and binaries are not committed.

Replay the source-bound qualification with Swift 6.4.2 and matching SDK:

```sh
python3 -B Adapters/KVJSON/Tools/qualify.py --output-dir .qualification/k1/replay
python3 -B Adapters/KVJSON/Tools/qualify.py --output-dir .qualification/k1/replay-wasi --wasm-sdk-path /path/to/installed
```

The Linux native runner emits environment-specific safeExec signal-reset
warnings separately from completed tests/runs. No compiler warnings were
admitted by the strict flags. Each Swift-JSON call owns a separate finite
budget; the composed adapter is not a single-meter implementation.
The wire marker and resource defaults are candidates, not a published stable
wire contract. Next R2: Apple SDK/floor and external distribution review;
evaluate stricter composed budgets and measured workload memory if required.
