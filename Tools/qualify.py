#!/usr/bin/env python3
"""Qualification of the K0 core, native external consumer, and optional WASI."""
import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
FLAGS = ["-Xswiftc", "-strict-concurrency=complete", "-Xswiftc", "-strict-memory-safety",
         "-Xswiftc", "-Werror", "-Xswiftc", "StrictMemorySafety"]


def source_hashes():
    files = [ROOT / "Package.swift"]
    for folder in ("Sources", "Tests", "Tools", "Specification", "Experiments"):
        files.extend(p for p in (ROOT / folder).rglob("*")
                     if p.is_file() and not any(x.startswith(".") or x == "__pycache__"
                                               for x in p.relative_to(ROOT).parts))
    return {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in sorted(files)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--swift", default=shutil.which("swift"))
    parser.add_argument("--wasm-sdk-path", type=Path)
    args = parser.parse_args()
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    report = {"format": "swift-kv-k01-qualification-v1", "status": "FAIL",
              "recordedAtUTC": datetime.now(timezone.utc).isoformat(),
              "scope": "in-memory K0 core and explicitly run lanes; not persistence or release",
              "sourceSHA256": source_hashes(), "steps": [],
              "notAdmitted": ["Apple SDK/deployment/runtime", "KVJSON", "KVSQLite",
                              "CAS/transactional batches/sync", "release"]}
    try:
        # Keep the swift driver entry-point name: do not resolve its symlink.
        swift = os.path.abspath(args.swift)
        bin_dir = Path(swift).parent

        def run(label, command):
            p = subprocess.run([str(x) for x in command], cwd=ROOT, text=True,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=300)
            log = p.stdout
            (out / (label + ".log")).write_text(log)
            report["steps"].append({"name": label, "exitCode": p.returncode,
                                    "logSHA256": hashlib.sha256(log.encode()).hexdigest()})
            if p.returncode:
                raise RuntimeError(f"{label} exited {p.returncode}; see log")
            print("PASS", label, flush=True)
            return log

        report["swift"] = run("compiler", [swift, "--version"]).strip()
        assert re.search(r"Swift version 6\.4\.2(?:\s|$)", report["swift"])
        report["target"] = json.loads(run("target", [bin_dir / "swiftc", "-print-target-info"]))["target"]
        manifest = json.loads(run("manifest", [swift, "package", "dump-package"]))
        graph = json.loads(run("graph", [swift, "package", "show-dependencies", "--format", "json"]))
        assert not manifest["dependencies"] and not graph["dependencies"]
        kv = next(t for t in manifest["targets"] if t["name"] == "KV")
        assert not kv["dependencies"] and "unsafeFlags" not in json.dumps(kv.get("settings", []))
        report["externalDependencies"] = 0

        for configuration in ("debug", "release"):
            log = run("tests-" + configuration, [swift, "test", "--scratch-path", out / "core-build",
                                             "-c", configuration, *FLAGS])
            result = re.findall(r"Test run with (\d+) tests[^\n]*passed", log)
            assert result and int(result[-1]) >= 14, "No actual Swift Testing summary"
            report[configuration + "Tests"] = int(result[-1])
        cmd = [swift, "run", "--package-path", ROOT / "Tools/ConsumerWitness",
               "--scratch-path", out / "consumer-native", "-c", "release", *FLAGS, "KVConsumerWitness"]
        assert "PASS KVConsumerWitness:" in run("consumer-native", cmd)

        catalog = ROOT / "Sources/KV/KV.docc"
        module = run("module-path", [swift, "build", "--scratch-path", out / "core-build",
                                    "--show-bin-path"]).strip()
        # Prove the ergonomic facade cannot bypass type/key/presence contracts.
        negative_patterns = {
            "mutable-subscript": r"(?i)get-only|read-only|immutable",
            "wrong-value": r"(?i)cannot convert value of type",
            "dictionary-literal": r"(?i)cannot convert value of type.*to specified type.*KVMap",
            "unvalidated-literal": r"(?i)cannot convert value of type",
            "textual-read-no-try": r"(?i)not marked with .try.|errors? thrown",
            "string-subscript-mutable": r"(?i)get-only|read-only|immutable",
        }
        negative_results = []
        negative_dir = out / "negative-sources"
        negative_dir.mkdir(exist_ok=True)
        for name, pattern in negative_patterns.items():
            src = negative_dir / (name + ".swift")
            shutil.copyfile(ROOT / "Tools/SurfaceNegative" / (name + ".swift.txt"), src)
            result = subprocess.run([str(bin_dir / "swiftc"), "-typecheck", "-swift-version", "6",
                                     "-I", module, str(src)], cwd=ROOT, text=True,
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=60)
            log = result.stdout
            label = "negative-" + name
            (out / (label + ".log")).write_text(log)
            assert result.returncode != 0 and re.search(pattern, log), (name, log)
            assert "no such module" not in log.lower(), (name, log)
            negative_results.append(name)
            report["steps"].append({"name": label, "exitCode": result.returncode,
                                    "expectedFailure": True,
                                    "logSHA256": hashlib.sha256(log.encode()).hexdigest()})
            print("PASS expected rejection", name, flush=True)
        report["negativeCompileTests"] = negative_results

        # A tested authoring hypothesis, kept outside the public core.
        assert "PASS declarative construction" in run("builder-experiment", [
            swift, "run", "--package-path", ROOT / "Experiments/Surface",
            "--scratch-path", out / "builder-experiment", "-c", "release",
            *FLAGS, "BuilderWitness"])
        symbols = out / "symbols"
        symbols.mkdir(exist_ok=True)
        run("symbols", [bin_dir / "swift-symbolgraph-extract", "-module-name", "KV",
                        "-I", module, "-target", report["target"]["triple"],
                        "-minimum-access-level", "public", "-skip-synthesized-members",
                        "-output-dir", symbols])
        # Include extension graph files if present, all explicitly located public symbols.
        all_symbols = []
        for f in symbols.glob("*.symbols.json"):
            all_symbols.extend(json.loads(f.read_text())["symbols"])
        assert all_symbols
        report["symbolCount"] = len(all_symbols)
        missing = ["/".join(s["pathComponents"]) for s in all_symbols
                   if "location" in s and not s.get("docComment")]
        assert not missing, f"Missing located symbol documentation: {missing}"
        report["locatedSymbolsWithoutComments"] = missing
        run("docc", [bin_dir / "docc", "convert", catalog, "--additional-symbol-graph-dir",
                     symbols, "--output-dir", out / "KV.doccarchive",
                     "--fallback-display-name", "KV", "--fallback-bundle-identifier",
                     "org.swift-kv.KV", "--warnings-as-errors"])
        report["doccRenderedRecords"] = len(list((out / "KV.doccarchive/data").rglob("*.json")))

        # Execute each complete Swift example independently in one external package.
        examples = [(f"{p.stem}-{i+1}", code)
                    for p in sorted(catalog.glob("*.md"))
                    for i, code in enumerate(re.findall(r"^\x60{3}swift\s*\n(.*?)^\x60{3}\s*$",
                                                        p.read_text(), re.M | re.S))]
        assert examples and all(code.startswith("import KV\n") for _, code in examples)
        doc_package = out / "documentation-consumer"
        src = doc_package / "Sources/Examples"
        src.mkdir(parents=True, exist_ok=True)
        manifest = '''// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Examples", dependencies: [.package(path: ROOT_PATH)],
targets: [.executableTarget(name: "Examples", dependencies: [.product(name: "KV", package: ROOT_NAME)])],
swiftLanguageModes: [.v6])
'''
        (doc_package / "Package.swift").write_text(manifest.replace("ROOT_PATH", json.dumps(str(ROOT)))
                                                  .replace("ROOT_NAME", json.dumps(ROOT.name)))
        program = ["import KV"]
        for i, (_, code) in enumerate(examples):
            program.append(f"func example{i}() throws {{\n" + code.removeprefix("import KV\n") + "\n}")
        for i, (name, _) in enumerate(examples):
            program.append(f'try example{i}(); print("PASS {name}")')
        (src / "main.swift").write_text("\n".join(program) + "\n")
        log = run("doc-examples", [swift, "run", "--package-path", doc_package,
                                   "--scratch-path", out / "doc-examples-build", *FLAGS, "Examples"])
        assert all(f"PASS {name}" in log for name, _ in examples)
        report["docExamples"] = [name for name, _ in examples]

        if args.wasm_sdk_path:
            opts = ["--package-path", ROOT / "Tools/ConsumerWitness",
                    "--scratch-path", out / "consumer-wasm", "--swift-sdks-path",
                    args.wasm_sdk_path.resolve(), "--swift-sdk", "swift-6.4.2-RELEASE_wasm", "-c", "release"]
            run("wasm-build", [swift, "build", *opts, *FLAGS])
            binary_dir = Path(run("wasm-bin-path", [swift, "build", *opts, "--show-bin-path"]).strip())
            binary = binary_dir / "KVConsumerWitness.wasm"
            runtime = bin_dir / "wasmkit"
            report["wasmRuntime"] = run("wasmkit-version", [runtime, "--version"]).strip()
            assert "PASS KVConsumerWitness:" in run("wasm-execute", [runtime, "run", binary])
            report["wasmSHA256"] = hashlib.sha256(binary.read_bytes()).hexdigest()
            report["wasmBytes"] = binary.stat().st_size
            report["wasi"] = "PASS"
        else:
            report["wasi"] = "HOLD: no matching SDK requested"
            report["notAdmitted"].append("WASI")
        assert source_hashes() == report["sourceSHA256"], "Source changed during qualification"
        report["status"] = "PASS"
    except Exception as exc:
        report["error"] = f"{type(exc).__name__}: {exc}"
    finally:
        (out / "receipt.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    return 0 if report["status"] == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())
