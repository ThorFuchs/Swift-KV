# K3 evidence

| File | What it records |
| --- | --- |
| [linux-wasi.json](linux-wasi.json) | `Tools/qualify.py` on Linux x86_64 with the WASI SDK: strict debug and release tests, consumer, negative compile tests, DocC and execution in WasmKit |
| [workloads-linux-baseline.json](workloads-linux-baseline.json) | `Tools/K3/workloads.py` with the sources of the K0.1 core |
| [workloads-linux.json](workloads-linux.json) | The same with the faster hashing and overwriting |

The results are explained in [Documentation/WORKLOADS.md](../../Documentation/WORKLOADS.md).
Open: Apple runs of this revision, runs on the oldest supported systems, and the API review.
