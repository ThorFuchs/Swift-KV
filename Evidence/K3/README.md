# K3 evidence

| File | What it records |
| --- | --- |
| [linux-wasi.json](linux-wasi.json) | `Tools/qualify.py` on Linux x86_64 with the WASI SDK: strict debug and release tests, consumer, negative compile tests, DocC and execution in WasmKit |
| [workloads-linux-baseline.json](workloads-linux-baseline.json) | `Tools/K3/workloads.py` with the sources of the K0.1 core |
| [workloads-linux.json](workloads-linux.json) | The same with the faster hashing and overwriting |
| [apple-ios.json](apple-ios.json) | `Tools/K1R2/apple.py --lane ios` with Xcode 27.2: strict debug and release tests in the iOS 27.2 simulator, release build for devices with deployment target 18.0. Simulator identifier removed |
| [oldest-systems.json](oldest-systems.json) | `Tools/K3/oldest_systems.py`: the consumer witness, built for macOS 15.0 and iOS 18.0 with Swift 6.4.2, ran on macOS 15.8.3 and in the iOS 18.0 simulator |

The results are explained in [Documentation/WORKLOADS.md](../../Documentation/WORKLOADS.md).
Open: Apple runs of this revision, runs on the oldest supported systems, and the API review.
