#!/usr/bin/env python3
"""Replay K1 source-bound native and optional actual WASI qualification."""
import argparse
import hashlib
import json
import pathlib
import re
import shutil
import subprocess
import datetime

ROOT = pathlib.Path(__file__).resolve().parents[3]
ADAPTER = ROOT / "Adapters/KVJSON"
CONSUMER = ADAPTER / "Examples/KVJSONConsumerWitness"
PIN = "7ee839c95df0f92c93d22e9e26e04f82fd29e83f"
FLAGS = ["-Xswiftc", "-strict-concurrency=complete", "-Xswiftc", "-strict-memory-safety",
         "-Xswiftc", "-Werror", "-Xswiftc", "StrictMemorySafety"]


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def source_hashes():
    files = [ROOT / "Package.swift",
             *[p for p in (ROOT / "Specification").glob("*.md") if p.is_file()],
             *[p for p in (ROOT / "Sources").rglob("*") if p.is_file()],
             *[p for p in (ROOT / "Tests").rglob("*") if p.is_file()],
             *[p for p in ADAPTER.rglob("*") if p.is_file()
               and not any(part.startswith(".") or part == "__pycache__"
                           for part in p.relative_to(ADAPTER).parts)]]
    return {str(p.relative_to(ROOT)): digest(p) for p in sorted(files)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", required=True, type=pathlib.Path)
    parser.add_argument("--swift", default=shutil.which("swift"))
    parser.add_argument("--wasm-sdk-path", type=pathlib.Path)
    parser.add_argument("--scratch-base", type=pathlib.Path,
                        help="Optional retained SwiftPM scratch base")
    args = parser.parse_args()
    if not args.swift:
        raise SystemExit("Swift 6.4.2 required")
    swift = str(pathlib.Path(args.swift).absolute())  # preserve swift entrypoint name
    bin_dir = pathlib.Path(swift).parent
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    scratch = args.scratch_base.resolve() if args.scratch_base else out / "builds"
    report = {"format": "swift-kv-k1-r1-v1", "status": "FAIL",
              "recordedAtUTC": datetime.datetime.now(datetime.timezone.utc).isoformat(),
              "steps": [], "notAdmitted": ["Apple SDK/runtime", "K2 SQLite",
                                            "production performance", "stable API/release"]}

    def run(label, command):
        p = subprocess.run([str(s) for s in command], cwd=ROOT, text=True,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=600)
        log = p.stdout
        (out / (label + ".log")).write_text(log)
        report["steps"].append({"name": label, "exitCode": p.returncode,
                                "logSHA256": hashlib.sha256(log.encode()).hexdigest()})
        if p.returncode:
            raise RuntimeError(f"{label} exited {p.returncode}; see log")
        print("PASS", label, flush=True)
        return log

    def check_pin(path):
        pins = json.loads((path / "Package.resolved").read_text())["pins"]
        assert len(pins) == 1
        state = pins[0]["state"]
        assert pins[0]["identity"] == "swift-json"
        assert state["revision"] == PIN and state["version"] == "1.13.0"

    def checkout_pin(label, path):
        p = path / "checkouts/Swift-JSON"
        rev = run(label, ["git", "-C", p, "rev-parse", "HEAD"]).strip()
        assert rev == PIN
        return rev

    try:
        # Capture committed lockfiles before resolution; no silently changed pin.
        check_pin(ADAPTER)
        check_pin(CONSUMER)
        report["sourceSHA256"] = source_hashes()
        report["swift"] = run("compiler", [swift, "--version"]).strip()
        assert re.search(r"Swift version 6\.4\.2(?:\s|$)", report["swift"])
        root_opts = ["--scratch-path", scratch / "root-build"]
        adapter_opts = ["--package-path", ADAPTER, "--scratch-path", scratch / "adapter-build"]
        consumer_opts = ["--package-path", CONSUMER, "--scratch-path", scratch / "consumer-native"]
        root_manifest = json.loads(run("root-manifest", [swift, "package", "dump-package"]))
        root_graph = json.loads(run("root-graph", [swift, "package", *root_opts, "show-dependencies", "--format", "json"]))
        assert not root_manifest["dependencies"] and not root_graph["dependencies"]
        report["rootExternalDependencies"] = 0
        report["rootTests"] = {}
        for mode in ("debug", "release"):
            test = run("root-tests-" + mode, [swift, "test", *root_opts, "-c", mode, *FLAGS])
            assert re.search(r"Test run with 14 tests[^\n]*passed", test)
            report["rootTests"][mode] = 14
        graph = json.loads(run("adapter-graph", [swift, "package", *adapter_opts, "show-dependencies", "--format", "json"]))
        names = {node["identity"]: node for node in graph["dependencies"]}
        assert set(names) == {"swift-kv", "swift-json"}, names
        assert not names["swift-kv"]["dependencies"] and not names["swift-json"]["dependencies"]
        assert names["swift-json"]["version"] == "1.13.0"
        report["adapterPin"] = checkout_pin("adapter-checkout", scratch / "adapter-build")
        for mode in ("debug", "release"):
            log = run("adapter-tests-" + mode, [swift, "test", *adapter_opts, "-c", mode, *FLAGS])
            counts = sorted(int(n) for n in re.findall(r"Test run with (\d+) tests[^\n]*passed", log))
            assert counts == [4, 12], counts
            report[mode + "Tests"] = sum(counts)
        graph = json.loads(run("consumer-graph", [swift, "package", *consumer_opts, "show-dependencies", "--format", "json"]))
        assert {node["identity"] for node in graph["dependencies"]} == {"kvjson", "swift-kv", "swift-json"}
        assert "PASS KVJSONConsumerWitness:" in run("consumer-native", [swift, "run", *consumer_opts, "-c", "release", *FLAGS, "KVJSONConsumerWitness"])
        checkout_pin("consumer-checkout", scratch / "consumer-native")
        report["nativeConsumer"] = "PASS"

        # DocC symbol coverage and example/replay identity. The code fence is an
        # exact copy of the external executable, not an unexecuted illustration.
        catalog = ADAPTER / "Sources/KVJSON/KVJSON.docc"
        source = (CONSUMER / "Sources/KVJSONConsumerWitness/main.swift").read_text().strip()
        code = re.findall(r"^\x60{3}swift\s*\n(.*?)^\x60{3}\s*$", (catalog/"GettingStarted.md").read_text(), re.M | re.S)
        assert len(code) == 1 and code[0].strip() == source
        report["docExamplesExecuted"] = 1
        module = run("module-path", [swift, "build", *adapter_opts, "--show-bin-path"]).strip()
        triple = json.loads(run("target", [bin_dir / "swiftc", "-print-target-info"]))["target"]["triple"]
        symbols = out / "symbols"
        symbols.mkdir(exist_ok=True)
        run("symbols", [bin_dir / "swift-symbolgraph-extract", "-module-name", "KVJSON",
                        "-I", module, "-target", triple, "-minimum-access-level", "public",
                        "-skip-synthesized-members", "-output-dir", symbols])
        found = [s for p in symbols.glob("*.symbols.json") for s in json.loads(p.read_text())["symbols"]]
        missing = ["/".join(s["pathComponents"]) for s in found if "location" in s and not s.get("docComment")]
        assert found and not missing, missing
        report["symbolCount"] = len(found)
        run("docc", [bin_dir/"docc", "convert", catalog, "--additional-symbol-graph-dir", symbols,
                     "--output-dir", out/"KVJSON.doccarchive", "--fallback-display-name", "KVJSON",
                     "--fallback-bundle-identifier", "org.swift-kv.KVJSON", "--warnings-as-errors"])
        report["doccRenderedRecords"] = len(list((out/"KVJSON.doccarchive/data").rglob("*.json")))

        if args.wasm_sdk_path:
            opts = ["--package-path", CONSUMER, "--scratch-path", scratch/"consumer-wasm",
                    "--swift-sdks-path", args.wasm_sdk_path.resolve(),
                    "--swift-sdk", "swift-6.4.2-RELEASE_wasm", "-c", "release"]
            run("wasm-build", [swift, "build", *opts, *FLAGS])
            checkout_pin("wasm-checkout", scratch/"consumer-wasm")
            directory = pathlib.Path(run("wasm-bin-path", [swift, "build", *opts, "--show-bin-path"]).strip())
            binary = directory / "KVJSONConsumerWitness.wasm"
            report["wasmRuntime"] = run("wasmkit-version", [bin_dir/"wasmkit", "--version"]).strip()
            assert "PASS KVJSONConsumerWitness:" in run("wasm-execute", [bin_dir/"wasmkit", "run", binary])
            report["wasmSHA256"] = digest(binary)
            report["wasmBytes"] = binary.stat().st_size
            report["wasi"] = "PASS"
        else:
            report["wasi"] = "HOLD: no matching SDK requested"
            report["notAdmitted"].append("WASI")
        check_pin(ADAPTER)
        check_pin(CONSUMER)
        assert source_hashes() == report["sourceSHA256"], "Source or pin changed during qualification"
        report["status"] = "PASS"
    except Exception as exc:
        report["error"] = f"{type(exc).__name__}: {exc}"
    finally:
        (out/"qualification.json").write_text(json.dumps(report, indent=2, sort_keys=True)+"\n")
    return 0 if report["status"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())
