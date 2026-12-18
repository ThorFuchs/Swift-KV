# K0.1 Developer Surface — 2026-12-16

Status: PASS for the tested native Swift 6.4.2 in-memory candidate and
explicitly run lanes. This is additive to K0, not API stability or release.

| Lane | Observed |
| --- | --- |
| strict concurrency and memory-safety build, warnings as errors | PASS |
| Swift Testing Debug / Release | 14/14 and 14/14 PASS |
| Root external dependencies | 0 |
| Expected compile-negative diagnostics | 6/6 PASS |
| Consumer-only result builder with explicit typed-throws closure | PASS |
| Inferred typed-throws builder closure (earlier experiment) | REJECTED, deliberately not public API |
| External consumer, native Linux release and actual WASI via WasmKit 0.3.1 | PASS |
| DocC | 54 extracted public symbols, 58 rendered records |
| Missing located public symbol comments | 0 |
| Executed DocC examples | 3/3 PASS |

[Source-bound qualification receipt](qualification.json) records 27 input file
digests and 22 steps, with actual exit codes (six expected compile negatives)
and log hashes. [Native toolchain receipt](native-toolchain.json) records
the already verified Swift 6.4.2 installation. The public repository deliberately includes compact source-bound receipts, not raw machine-local run logs. The original qualification evidence bundle is retained separately.
The earlier inferred-closure experiment produced a compiler error converting
any Error to KVError; its source is included as historical separate evidence; the raw log is retained separately.
The explicit closure variant later passed. No claim is made about every
Swift builder or other Swift compiler versions.

The first negative-diagnostic matcher anticipated the words "dictionary
literal"; the compiler correctly rejected a dictionary literal using a
conversion diagnostic instead. The matcher was tightened to that observed
type mismatch and the complete final qualification rerun.

Reproduce with exact tools installed:

    python3 -B Tools/qualify.py --output-dir .qualification/k01/replay
    python3 -B Tools/qualify.py --output-dir .qualification/k01/replay-wasi --wasm-sdk-path /path/to/installed

The final WASI executable was built and run, not merely cross-compiled. The
full Swift Testing suite was run on Linux, not WASI. SwiftPM's safeExec emitted
host signal-reset warnings separately from successful builds/executions.
Apple SDK/deployment/runtime, memory/performance benchmarks, backend adapters,
CAS, transaction/sync semantics and release remain unqualified. The Result
Builder is an experiment outside the exported KV package.

## Import verification — 2026-12-18

The original qualification bundle was recovered and checked byte-for-byte against its recorded SHA-256. All 27 source digests and all 22 referenced log digests matched. The public import preserves every qualified source file exactly; only unqualified coordination prose, evidence README files, gitignore and handoff documentation were edited. No new compiler run occurred during this import.
