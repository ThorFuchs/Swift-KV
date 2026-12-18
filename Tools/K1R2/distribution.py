#!/usr/bin/env python3
"""Real SwiftPM SCM resolution witnesses via disposable file:// Git repositories.

This does NOT publish a package, modify the root manifest, use path dependencies,
or establish GitHub transport availability. The successful standalone tree is
a topology witness; public repository creation and stable core versions are
separate owner decisions.
"""
import argparse
import datetime
import hashlib
import json
import pathlib
import re
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASELINE_TREE = "b8088662187c1c8b5ef7883bbb30e64d1a12ff77"
PIN = "7ee839c95df0f92c93d22e9e26e04f82fd29e83f"
FLAGS = ["-Xswiftc", "-strict-concurrency=complete", "-Xswiftc", "-strict-memory-safety",
         "-Xswiftc", "-Werror", "-Xswiftc", "StrictMemorySafety"]


def require(condition, reason):
    if not condition:
        raise RuntimeError(reason)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json-repository", type=pathlib.Path, required=True)
    parser.add_argument("--source-revision", required=True, help="Local R1 commit matching published tree")
    parser.add_argument("--output-dir", type=pathlib.Path, required=True)
    args = parser.parse_args()
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=False)
    report = {"format": "swift-kv-k1-r2-distribution-v1", "status": "HOLD",
              "recordedAtUTC": datetime.datetime.now(datetime.timezone.utc).isoformat(),
              "transport": "file:// actual SwiftPM source-control resolution; not GitHub HTTPS",
              "publishedR1Tree": BASELINE_TREE, "publishedR1": "468458449d6f92bfd7fec24d10967b7883878571",
              "steps": [], "notAdmitted": ["remote HTTPS adapter consumption", "new public repository",
                                            "stable release", "K2"]}
    receipt = out / "qualification.json"

    def run(label, command, cwd=ROOT, reject=None, timeout=600):
        p = subprocess.run([str(x) for x in command], cwd=cwd, stdout=subprocess.PIPE,
                           stderr=subprocess.STDOUT, timeout=timeout)
        (out / (label + ".log")).write_bytes(p.stdout)
        log = p.stdout.decode("utf-8", errors="replace")
        report["steps"].append({"name": label, "exitCode": p.returncode,
                                "logSHA256": hashlib.sha256(p.stdout).hexdigest(),
                                **({"expectedRejection": True} if reject else {})})
        if reject:
            require(p.returncode != 0 and re.search(reject, log, re.I | re.S), label + ": wrong failure")
            require("no such module" not in log.lower(), label + ": missing module")
        else:
            require(p.returncode == 0, label + ": failed; see log")
        print("PASS", label, flush=True)
        return log

    def package(path, manifest, source):
        (path / "Sources/Probe").mkdir(parents=True)
        (path / "Package.swift").write_text(manifest)
        (path / "Sources/Probe/main.swift").write_text(source)

    def scm_url(path):
        return json.dumps(path.as_uri())

    def pin_check(path, expected):
        pins = json.loads((path / "Package.resolved").read_text())["pins"]
        by_id = {p["identity"]: p for p in pins}
        require(set(by_id) == set(expected), "unexpected resolved graph")
        for identity, revision in expected.items():
            require(by_id[identity]["state"]["revision"] == revision, "pin mismatch: " + identity)
        return by_id

    try:
        report["swift"] = run("compiler", ["swift", "--version"]).strip()
        require(re.search(r"Swift version 6\.4\.2(?:\s|$)", report["swift"]), "exact toolchain required")
        revision = run("core-revision", ["git", "rev-parse", args.source_revision]).strip()
        require(run("core-tree", ["git", "rev-parse", revision + "^{tree}"]).strip() == BASELINE_TREE,
                "local core tree differs from verified published R1")
        require(run("json-tag", ["git", "-C", args.json_repository.resolve(), "rev-parse", "1.13.0^{commit}"]).strip() == PIN,
                "Swift-JSON tag revision mismatch")
        report["localR1"] = revision
        report["jsonPin"] = PIN
        report["status"] = "FAIL"
        repos = out / "repos"
        repos.mkdir()
        core, json_repo = repos / "Swift-KV.git", repos / "Swift-JSON.git"
        run("clone-core", ["git", "clone", "--bare", "--no-hardlinks", ROOT, core])
        run("clone-json", ["git", "clone", "--bare", "--no-hardlinks", args.json_repository.resolve(), json_repo])
        core_dep = f'.package(url: {scm_url(core)}, revision: "{revision}")'
        json_dep = f'.package(url: {scm_url(json_repo)}, exact: "1.13.0")'
        missing = out / "negative-package"
        package(missing, f"""// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Probe", dependencies: [{core_dep}],
 targets: [.executableTarget(name: "Probe", dependencies: [.product(name: "KVJSON", package: "Swift-KV")])])
""", "import KVJSON\n")
        run("nested-product-rejection", ["swift", "build", "--package-path", missing,
                                         "--scratch-path", out / "negative-build"],
            reject=r"product ['\"]KVJSON['\"].*not found in package ['\"]Swift-KV['\"]")
        report["nestedRemoteProduct"] = "FAIL: repository root exposes KV only (expected witnessed rejection)"
        positive = out / "core-consumer"
        package(positive, f"""// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Probe", dependencies: [{core_dep}],
 targets: [.executableTarget(name: "Probe", dependencies: [.product(name: "KV", package: "Swift-KV")])])
""", (ROOT / "Tools/ConsumerWitness/Sources/KVConsumerWitness/main.swift").read_text())
        result = run("core-scm-consumer", ["swift", "run", "--package-path", positive,
                       "--scratch-path", out / "core-build", "-c", "release", *FLAGS, "Probe"])
        require("PASS KVConsumerWitness:" in result, "core consumer did not run")
        pin_check(positive, {"swift-kv": revision})
        report["coreSCMConsumer"] = "PASS"

        # Candidate standalone root in a disposable local repository. No tags,
        # production remotes, or changes to the development adapter.
        work = out / "standalone-source"
        work.mkdir()
        source = ROOT / "Adapters/KVJSON/Sources"
        require(not run("adapter-diff", ["git", "diff", revision, "--", "Adapters/KVJSON/Sources/KVJSON/KVJSON.swift"]).strip(),
                "adapter source diverged from R1")
        shutil.copytree(source, work / "Sources")
        (work / "Package.swift").write_text(f"""// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Swift-KV-JSON", platforms: [.macOS(.v15), .iOS(.v18)],
 products: [.library(name: "KVJSON", targets: ["KVJSON"])],
 dependencies: [{core_dep}, {json_dep}],
 targets: [.target(name: "KVJSON", dependencies: [.product(name: "KV", package: "Swift-KV"), .product(name: "JSON", package: "Swift-JSON")])],
 swiftLanguageModes: [.v6])
""")
        run("standalone-init", ["git", "init", "-b", "candidate", work])
        run("standalone-add", ["git", "-C", work, "add", "."])
        run("standalone-commit", ["git", "-C", work, "-c", "user.name=Qualification Witness",
                                  "-c", "user.email=witness@invalid", "commit", "-m", "Disposable K1-R2 distribution topology"])
        standrev = run("standalone-revision", ["git", "-C", work, "rev-parse", "HEAD"]).strip()
        bare = repos / "Swift-KV-JSON.git"
        run("clone-standalone", ["git", "clone", "--bare", "--no-hardlinks", work, bare])
        adapter_dep = f'.package(url: {scm_url(bare)}, revision: "{standrev}")'
        consumer = out / "adapter-consumer"
        package(consumer, f"""// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Probe", dependencies: [{core_dep}, {json_dep}, {adapter_dep}],
 targets: [.executableTarget(name: "Probe", dependencies: [.product(name: "KV", package: "Swift-KV"),
 .product(name: "JSON", package: "Swift-JSON"), .product(name: "KVJSON", package: "Swift-KV-JSON")])],
 swiftLanguageModes: [.v6])
""", (ROOT / "Tools/K1R2/Consumer.swift").read_text())
        scratch = out / "adapter-build"
        result = run("adapter-scm-consumer", ["swift", "run", "--package-path", consumer,
                      "--scratch-path", scratch, "-c", "release", *FLAGS, "Probe"])
        require("PASS K1R2:" in result, "adapter consumer did not execute")
        pins = pin_check(consumer, {"swift-kv": revision, "swift-json": PIN, "swift-kv-json": standrev})
        require(pins["swift-json"]["state"]["version"] == "1.13.0", "version mismatch")
        report["actualResolvedPins"] = {key: value["state"] for key, value in pins.items()}
        for name, actual in [("Swift-KV", revision), ("Swift-JSON", PIN), ("Swift-KV-JSON", standrev)]:
            actual_checkout = run("checkout-" + name.lower(), ["git", "-C", scratch / "checkouts" / name, "rev-parse", "HEAD"]).strip()
            require(actual_checkout == actual, "actual checkout mismatch")
        report["standaloneSCMConsumer"] = "PASS"
        module = pathlib.Path(run("build-path", ["swift", "build", "--package-path", consumer,
                                      "--scratch-path", scratch, "-c", "release", "--show-bin-path"]).strip())
        # Compile negative witnesses only after a real positive import/execution.
        negatives = [
            ("wrong-map-type", "let c = try KVJSONCodec(); _ = try c.encode(KVMap<String>())", r"cannot convert value of type|conflicting arguments to generic parameter"),
            ("missing-try", "let c = KVJSONCodec()", r"not marked with .try.|errors? thrown"),
            ("immutable-limits", "var c = try KVJSONCodec(); c.mapLimits = .default", r"let constant|immutable|get-only"),
        ]
        for label, body, pattern in negatives:
            negative = out / (label + ".swift")
            negative.write_text("import KV\nimport JSON\nimport KVJSON\n" + body + "\n")
            run("negative-" + label, ["swiftc", "-typecheck", "-swift-version", "6",
                                     "-I", module, "-I", module / "Modules", negative], reject=pattern)
        report["negativeCompileWitnesses"] = [label for label, _, _ in negatives]
        report["apiReviewWitness"] = "PASS"
        report["status"] = "PASS: local SCM topology and API witnesses; remote distribution HOLD"
    except Exception as exc:
        report["reason"] = f"{type(exc).__name__}: {exc}"
        print(report["status"], report["reason"], file=sys.stderr)
    finally:
        receipt.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
    return 0 if report["status"].startswith("PASS") else 1


if __name__ == "__main__":
    sys.exit(main())
