#!/usr/bin/env python3
"""K1-R2 Apple qualification: fail-closed, exact selected compiler, real runtime."""
import argparse
import datetime
import hashlib
import json
import os
import pathlib
import platform
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
ADAPTER = ROOT / "Adapters/KVJSON"
PIN = "7ee839c95df0f92c93d22e9e26e04f82fd29e83f"
FLAGS = ["-Xswiftc", "-strict-concurrency=complete", "-Xswiftc", "-strict-memory-safety",
         "-Xswiftc", "-Werror", "-Xswiftc", "StrictMemorySafety"]


def require(condition, reason):
    if not condition:
        raise RuntimeError(reason)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lane", choices=["macos", "ios"], required=True)
    parser.add_argument("--output-dir", type=pathlib.Path, required=True)
    args = parser.parse_args()
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    report = {"format": "swift-kv-k1-r2-apple-v1", "lane": args.lane,
              "status": "HOLD", "steps": [], "recordedAtUTC": datetime.datetime.now(datetime.timezone.utc).isoformat(),
              "host": platform.platform(), "architecture": platform.machine(),
              "notAdmitted": ["physical iOS device execution", "minimum OS runtime unless explicitly observed",
                              "App Store/distribution", "K2"]}
    receipt = out / "qualification.json"

    def run(label, command, cwd=ROOT, timeout=1800):
        proc = subprocess.run([str(x) for x in command], cwd=cwd, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, timeout=timeout)
        log = proc.stdout
        (out / (label + ".log")).write_bytes(log)
        report["steps"].append({"name": label, "exitCode": proc.returncode,
                                "logSHA256": hashlib.sha256(log).hexdigest()})
        require(proc.returncode == 0, f"{label} exited {proc.returncode}; see log")
        print("PASS", label, flush=True)
        return log.decode("utf-8", errors="replace")

    def structured(label, command, key, cwd=ROOT):
        # xcodebuild -list -json can precede JSON with package-resolution chatter.
        # Admit exactly one complete JSON object with the requested key; retain
        # the full raw tool output and reject ambiguous/missing data.
        log = run(label, command, cwd=cwd)
        decoder = json.JSONDecoder()
        try:
            obj = json.loads(log)
        except ValueError:
            obj = None
        if isinstance(obj, dict) and any(k in obj for k in key):
            return obj
        values = []
        for match in re.finditer(r"(?m)^\{", log):
            try:
                obj, end = decoder.raw_decode(log, match.start() + len(match.group()) - 1)
            except ValueError:
                continue
            if isinstance(obj, dict) and any(k in obj for k in key):
                values.append(obj)
        require(len(values) == 1, f"{label}: expected exactly one matching JSON object")
        return values[0]

    def checkout(label, parent):
        candidates = [p for p in parent.iterdir() if p.name.lower() == "swift-json"]
        require(len(candidates) == 1, "one actual Swift-JSON checkout required")
        require(run(label, ["git", "-C", candidates[0], "rev-parse", "HEAD"]).strip() == PIN,
                "Swift-JSON checkout differs from exact K1 pin")

    def pins():
        for path in [ADAPTER, ADAPTER / "Examples/KVJSONConsumerWitness"]:
            entries = json.loads((path / "Package.resolved").read_text())["pins"]
            require(len(entries) == 1 and entries[0]["identity"] == "swift-json"
                    and entries[0]["state"] == {"revision": PIN, "version": "1.13.0"},
                    "wrong or changed package lock")

    try:
        report["sourceCommit"] = run("commit", ["git", "rev-parse", "HEAD"]).strip()
        report["sourceTree"] = run("tree", ["git", "rev-parse", "HEAD^{tree}"]).strip()
        report["sourceStatusBefore"] = run("git-status", ["git", "status", "--porcelain", "--untracked-files=no"])
        require(not report["sourceStatusBefore"], "Apple replay requires clean tracked tree")
        require(platform.system() == "Darwin" and platform.machine() == "arm64", "real Apple Silicon host required")
        report["developerDir"] = os.environ.get("DEVELOPER_DIR")
        report["swift"] = run("compiler", ["xcrun", "swift", "--version"]).strip()
        print(report["swift"], flush=True)
        require(re.search(r"Swift version 6\.4\.2(?:\s|$)", report["swift"]), "exact Swift 6.4.2 not selected")
        report["xcode"] = run("xcode", ["xcodebuild", "-version"]).strip()
        report["macOS"] = run("macos-version", ["sw_vers"]).strip()
        report["macSDK"] = run("mac-sdk", ["xcrun", "--sdk", "macosx", "--show-sdk-version"]).strip()
        pins()
        report["status"] = "FAIL"
        report["tests"] = {}
        if args.lane == "macos":
            root_manifest = structured("root-manifest", ["xcrun", "swift", "package", "dump-package"], ["dependencies"])
            require(not root_manifest["dependencies"], "root gained dependencies")
            for name, path, count in [("core", ROOT, 16), ("adapter", ADAPTER, 16)]:
                scratch = out / (name + "-build")
                for mode in ("debug", "release"):
                    log = run(name + "-" + mode, ["xcrun", "swift", "test", "--package-path", path,
                              "--scratch-path", scratch, "-c", mode, *FLAGS])
                    # Swift Testing emits one summary for each suite/test run.
                    counts = sorted(int(n) for n in re.findall(r"Test run with (\d+) tests[^\n]*passed", log))
                    require(counts == ([16] if name == "core" else [4, 12]), f"unexpected tests: {counts}")
                    report["tests"][name + "-" + mode] = count
                if name == "adapter":
                    checkout("adapter-pin", scratch / "checkouts")
            consumer = ADAPTER / "Examples/KVJSONConsumerWitness"
            scratch = out / "consumer-build"
            result = run("native-consumer", ["xcrun", "swift", "run", "--package-path", consumer,
                         "--scratch-path", scratch, "-c", "release", *FLAGS, "KVJSONConsumerWitness"])
            require("PASS KVJSONConsumerWitness:" in result, "independent consumer did not run")
            checkout("consumer-pin", scratch / "checkouts")
            report["nativeConsumer"] = "PASS"
        else:
            report["iOSSDK"] = run("ios-sdk", ["xcrun", "--sdk", "iphoneos", "--show-sdk-version"]).strip()
            report["simulatorSDK"] = run("sim-sdk", ["xcrun", "--sdk", "iphonesimulator", "--show-sdk-version"]).strip()
            devices = structured("simulators", ["xcrun", "simctl", "list", "devices", "available", "-j"], ["devices"])["devices"]
            sdk_runtime = tuple(int(x) for x in report["simulatorSDK"].split(".")[:2])
            # Device-specific runtimes such as "iOS-27-2-iPhone19-4" are not general iOS runtimes.
            matches = [(re.fullmatch(r"com\.apple\.CoreSimulator\.SimRuntime\.iOS-(\d+(?:-\d+)+)", runtime), entries)
                       for runtime, entries in devices.items()]
            choices = [(tuple(int(x) for x in match.group(1).split("-")), device)
                       for match, entries in matches if match
                       for device in entries if device.get("isAvailable") and device["name"].startswith("iPhone")]
            choices = [pair for pair in choices if pair[0][:2] == sdk_runtime]
            require(choices, "no available iPhone simulator matching the selected iOS simulator SDK")
            runtime, device = max(choices, key=lambda pair: pair[0])
            report["simulator"] = {"runtime": ".".join(map(str, runtime)), "name": device["name"], "udid": device["udid"]}
            for name, path, schemes, count in [
                ("core", ROOT, ["Swift-KV-Package", "KV", "Swift-KV"], 16),
                ("adapter", ADAPTER, ["KVJSON-Package", "KVJSON"], 16)]:
                listing = structured(name + "-schemes", ["xcodebuild", "-list", "-json"], ["workspace", "project"], cwd=path)
                available = listing.get("workspace", listing.get("project", {})).get("schemes", [])
                scheme = next((s for s in schemes if s in available), None)
                require(scheme, f"no matching package scheme: {available}")
                clones = out / (name + "-clones")
                common = ["xcodebuild", "-scheme", scheme, "-clonedSourcePackagesDirPath", clones,
                          "CODE_SIGNING_ALLOWED=NO", "SWIFT_STRICT_CONCURRENCY=complete",
                          # Xcode suppresses warnings in remote packages, which conflicts with -Werror.
                          "SWIFT_SUPPRESS_WARNINGS=NO",
                          "OTHER_SWIFT_FLAGS=$(inherited) -strict-memory-safety -Werror StrictMemorySafety"]
                for mode in ("Debug", "Release"):
                    label = name + "-sim-" + mode.lower()
                    bundle = out / (label + ".xcresult")
                    run(label, common + ["-configuration", mode, "-destination",
                        "platform=iOS Simulator,id=" + device["udid"], "-derivedDataPath",
                        out / (name + "-sim-build"), "-parallel-testing-enabled", "NO",
                        "-resultBundlePath", bundle, "test"], cwd=path)
                    summary = structured(label + "-summary", ["xcrun", "xcresulttool", "get",
                                                  "test-results", "summary", "--format", "json", "--path", bundle],
                                                  ["totalTestCount"])
                    require(summary.get("totalTestCount") == count and summary.get("passedTests") == count
                            and summary.get("failedTests") == 0 and summary.get("skippedTests") == 0,
                            f"unexpected simulator test summary: {summary}")
                    report["tests"][label] = count
                # Deployment target is product compatibility, not execution on iOS 18.
                run(name + "-device-release", common + ["-configuration", "Release", "-destination",
                    "generic/platform=iOS", "-derivedDataPath", out / (name + "-device-build"),
                    "IPHONEOS_DEPLOYMENT_TARGET=18.0", "build"], cwd=path)
                if name == "adapter":
                    checkout("adapter-pin", clones / "checkouts")
            report["deviceSDKCompile"] = "PASS"
        pins()
        require(not run("git-status-after", ["git", "status", "--porcelain", "--untracked-files=no"]), "tracked source changed")
        report["status"] = "PASS"
    except Exception as exc:
        report["reason"] = f"{type(exc).__name__}: {exc}"
        print(report["status"], report["reason"], file=sys.stderr)
    finally:
        receipt.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    return 0 if report["status"] == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
