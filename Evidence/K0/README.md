# K0 qualification — 2026-12-16

Historical K0 baseline: PASS for its original source hashes and explicitly run lanes. The working tree has since advanced to K0.1; see [current evidence](../K01/README.md). Historical receipt hashes intentionally refer to the earlier K0 snapshot.
Source-bound, task-local qualification; no release or persistence admission.

| Lane | Result |
| --- | --- |
| Swift 6.4.2 (Linux x86_64, Ubuntu 24.04 distribution on Debian 13.7 host) | PASS |
| Strict concurrency and memory-safety build, warnings as errors | PASS |
| Swift Testing debug | 10/10 PASS |
| Swift Testing optimized release | 10/10 PASS |
| Root external dependency graph | 0 |
| Independent SwiftPM consumer, native Linux release | PASS |
| Independent SwiftPM consumer, real WASI build + WasmKit 0.3.1 execution | PASS |
| DocC | 45 extracted public symbols, 49 rendered records, warnings-as-errors PASS |
| Public located symbols missing doc comments | 0 |
| Compiled and executed DocC examples | 2/2 PASS |

[Machine receipt](qualification.json) binds the core source, specification,
fixture and harness SHA-256 digests, exact executed steps, platform and Wasm
artifact digest. Raw run logs and the original source snapshot are retained separately; the public repository contains the compact historical receipt. [Native toolchain
receipt](native-toolchain.json) records the verified task-local compiler
installation; the WASI SDK was reused from the same task-local Swift 6.4.2
toolchain setup. SwiftPM's safeExec emitted environment-specific signal reset
warnings on this host even though the actual consumer and examples exited
successfully. No Apple SDK or runtime was exercised.

The historical K0 receipt refers to the earlier source snapshot, not this checkout. To replay the current candidate use the [K0.1 harness instructions](../K01/README.md). Historical commands (for the original snapshot only):

    python3 -B Tools/qualify.py --output-dir .qualification/k0/replay
    python3 -B Tools/qualify.py --output-dir .qualification/k0/replay-wasi --wasm-sdk-path /path/to/installed

The second command requires the installed matching Swift WASI SDK. Build
outputs and SDK binaries are not vendored. K0 does not qualify Apple
deployment floors, persistence codecs/adapters, concurrency across shared
mutations, production workload performance, CAS, transactions, sync, API
stability, or a release. Default resource limits remain provisional.

WASI SDK archive SHA-256: `83baca83553f8c443cda7b84800912e6e709c3acd2e7ebf277794ca5836c0da5`.
Detached signature file SHA-256: `b988f29f97fad98168128587cc52d03cd2638c9e8d425e6e7b14a9e1ae62ba7f`.
