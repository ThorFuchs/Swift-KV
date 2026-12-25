#!/usr/bin/env python3
"""Run the KV consumer witness on the oldest systems Package.swift declares.

Swift 6.4.2 needs a newer Mac than those systems, so this works in two steps:
`build` compiles the witness with the declared deployment targets on a current Mac,
`run` executes exactly those files on macOS 15 and in an iOS 18.0 simulator.
"""
import argparse
import hashlib
import json
import pathlib
import platform
import re
import shutil
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
MACOS, IOS = "15.0", "18.0"
SUCCESS = "PASS KVConsumerWitness:"
TARGETS = {"macos": ("macosx", f"arm64-apple-macosx{MACOS}", "MACOS", MACOS),
           "ios-simulator": ("iphonesimulator", f"arm64-apple-ios{IOS}-simulator", "IOSSIMULATOR", IOS)}
FLAGS = ["-swift-version", "6", "-O", "-strict-concurrency=complete", "-strict-memory-safety",
         "-warnings-as-errors"]


def require(condition, reason):
    if not condition:
        raise RuntimeError(reason)


def output(*command):
    done = subprocess.run([str(x) for x in command], text=True,
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    require(done.returncode == 0, f"{command[0]} {command[1]} exited {done.returncode}:\n{done.stdout}")
    return done.stdout.strip()


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def compile_witness(prefix, flags, destination):
    """Builds the KV module and the unchanged consumer witness against it."""
    with tempfile.TemporaryDirectory() as folder:
        output(*prefix, *flags, "-parse-as-library", "-wmo", "-module-name", "KV", "-emit-module",
               "-emit-module-path", f"{folder}/KV.swiftmodule", "-emit-library", "-static",
               "-o", f"{folder}/libKV.a", *sorted((ROOT / "Sources/KV").glob("*.swift")))
        output(*prefix, *flags, "-I", folder, "-L", folder, "-lKV", "-module-name", "KVConsumerWitness",
               "-o", destination, ROOT / "Tools/ConsumerWitness/Sources/KVConsumerWitness/main.swift")


def build(folder):
    manifest = (ROOT / "Package.swift").read_text()
    require(".macOS(.v15), .iOS(.v18)" in manifest, "Package.swift declares other systems")
    swift = output("xcrun", "swiftc", "--version")
    require(re.search(r"Swift version 6\.4\.2(?:\s|$)", swift), f"Swift 6.4.2 required: {swift}")
    report = {"format": "swift-kv-k3-oldest-systems-v1", "sourceCommit": output("git", "-C", ROOT, "rev-parse", "HEAD"),
              "swift": swift, "xcode": output("xcodebuild", "-version"), "builtOn": output("sw_vers", "-productVersion"),
              "witnesses": {}}
    require(not output("git", "-C", ROOT, "status", "--porcelain", "--untracked-files=no"), "tracked files changed")
    for name, (sdk, triple, expected_platform, minimum) in TARGETS.items():
        binary = folder / f"KVConsumerWitness-{name}"
        compile_witness(["xcrun", "--sdk", sdk, "swiftc", "-target", triple], FLAGS, binary)
        header = output("xcrun", "vtool", "-show-build", binary)
        require(re.search(rf"platform {expected_platform}\s+minos {re.escape(minimum)}\s", header), header)
        report["witnesses"][name] = {"target": triple, "minimumSystem": minimum, "sha256": digest(binary)}
        print("BUILT", name, flush=True)
    (folder / "build.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")


def ios_runtime():
    runtimes = json.loads(output("xcrun", "simctl", "list", "runtimes", "available", "-j"))["runtimes"]
    return next((r for r in runtimes if r.get("platform") == "iOS" and r["version"] == IOS), None)


def run(folder):
    report = json.loads((folder / "build.json").read_text())
    for name, witness in report["witnesses"].items():
        binary = folder / f"KVConsumerWitness-{name}"
        require(digest(binary) == witness["sha256"], f"{name}: not the file that was built")
        binary.chmod(0o755)
    system = output("sw_vers", "-productVersion")
    require(platform.machine() == "arm64" and system.split(".")[0] == MACOS.split(".")[0],
            f"macOS {MACOS} family on arm64 required, found {system}")
    log = output(folder / "KVConsumerWitness-macos", "run")
    require(SUCCESS in log, log)
    report["witnesses"]["macos"].update(ranOn=f"macOS {system}", result="PASS")
    print("PASS macOS", system, flush=True)

    runtime = ios_runtime()
    if runtime is None:
        # Hosted Macs carry only the newest iOS 18 simulators.
        output("xcodebuild", "-downloadPlatform", "iOS", "-buildVersion", IOS)
        runtime = ios_runtime()
    require(runtime, f"no iOS {IOS} runtime, even after downloading it")
    phone = next(d for d in runtime["supportedDeviceTypes"] if d["productFamily"] == "iPhone")
    device = output("xcrun", "simctl", "create", "kv-oldest-ios", phone["identifier"], runtime["identifier"])
    try:
        output("xcrun", "simctl", "bootstatus", device, "-b")
        log = output("xcrun", "simctl", "spawn", device, folder / "KVConsumerWitness-ios-simulator")
        require(SUCCESS in log, log)
    finally:
        subprocess.run(["xcrun", "simctl", "delete", device], check=False)
    report["witnesses"]["ios-simulator"].update(
        ranOn=f"{runtime['name']} ({runtime['buildversion']}), {phone['name']}", result="PASS")
    print("PASS", runtime["name"], flush=True)
    (folder / "oldest-systems.json").write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("step", choices=["build", "run", "host"],
                        help="host: compile and run the witness for this machine, to check the recipe")
    parser.add_argument("--folder", type=pathlib.Path, required=True)
    args = parser.parse_args()
    folder = args.folder.resolve()
    folder.mkdir(parents=True, exist_ok=True)
    if args.step == "host":
        compile_witness([shutil.which("swiftc")], FLAGS, folder / "KVConsumerWitness-host")
        log = output(folder / "KVConsumerWitness-host", "run")
        require(SUCCESS in log, log)
        print(log)
    else:
        {"build": build, "run": run}[args.step](folder)


if __name__ == "__main__":
    main()
