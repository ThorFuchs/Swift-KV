#!/usr/bin/env python3
"""Build Experiments/Workloads and record its timings and memory as one JSON file.

Timings are nanoseconds per operation: median, fastest and slowest of the rounds.
Memory is the peak a process of its own adds while it holds the entries.
"""
import argparse
import json
import pathlib
import platform
import statistics
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]
FLAGS = ["-Xswiftc", "-strict-concurrency=complete", "-Xswiftc", "-strict-memory-safety",
         "-Xswiftc", "-Werror", "-Xswiftc", "StrictMemorySafety"]


def output(command, **options):
    return subprocess.run([str(x) for x in command], check=True, text=True,
                          stdout=subprocess.PIPE, **options).stdout


def processor():
    if platform.system() == "Darwin":
        return output(["sysctl", "-n", "machdep.cpu.brand_string"]).strip()
    for line in pathlib.Path("/proc/cpuinfo").read_text().splitlines():
        if line.startswith("model name"):
            return line.split(":", 1)[1].strip()
    return platform.machine()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=pathlib.Path, required=True)
    parser.add_argument("--package-root", type=pathlib.Path, default=ROOT,
                        help="measure another checkout of this repository")
    parser.add_argument("--scratch-path", type=pathlib.Path)
    parser.add_argument("--entries", type=int, default=100_000)
    parser.add_argument("--rounds", type=int, default=5)
    args = parser.parse_args()

    package = args.package_root.resolve() / "Experiments/Workloads"
    scratch = (args.scratch_path or package / ".build").resolve()
    build = ["swift", "build", "--package-path", package, "--scratch-path", scratch,
             "-c", "release", *FLAGS]
    subprocess.run([str(x) for x in build], check=True)
    binary = pathlib.Path(output([*build, "--show-bin-path"]).strip()) / "KVWorkloads"

    timings, memory = [], []
    for shape in ("short", "unicode", "long"):
        for line in output([binary, "time", shape, args.entries, args.rounds]).splitlines():
            row = json.loads(line)
            samples = row["nanosecondsPerOperation"]
            timings.append({"keys": shape, "keyBytes": row["keyBytes"], "name": row["name"],
                            "median": round(statistics.median(samples), 1),
                            "fastest": min(samples), "slowest": max(samples)})
        for kind in ("map", "sorted", "reference"):
            row = json.loads(output([binary, kind, shape, args.entries]))
            memory.append({"keys": shape, "keyBytes": row["keyBytes"], "holds": kind,
                           "addedPeakBytes": row["addedPeakBytes"]})
        print("measured", shape, flush=True)

    report = {"format": "swift-kv-k3-workloads-v1", "entries": args.entries, "rounds": args.rounds,
              "unit": "nanoseconds per operation",
              "swift": output(["swift", "--version"], stderr=subprocess.DEVNULL).strip(),
              "system": f"{platform.system()} {platform.machine()}", "processor": processor(),
              "timings": timings, "memory": memory}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
