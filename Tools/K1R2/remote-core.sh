#!/usr/bin/env bash
# Real HTTPS SCM boundary, no local dependency mirror or package cache.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
BASE=${1:?output directory required}
mkdir -p "$BASE"
BASE=$(cd "$BASE" && pwd)
REV=468458449d6f92bfd7fec24d10967b7883878571
TREE=b8088662187c1c8b5ef7883bbb30e64d1a12ff77
mkdir -p "$BASE/core/Sources/Probe" "$BASE/negative/Sources/Probe"
swift --version | tee "$BASE/compiler.log"
grep -Eq 'Swift version 6\.4\.2([[:space:]]|$)' "$BASE/compiler.log"
cat > "$BASE/core/Package.swift" <<EOF
// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Probe", dependencies: [.package(url: "https://github.com/ThorFuchs/Swift-KV.git", revision: "$REV")], targets: [.executableTarget(name: "Probe", dependencies: [.product(name: "KV", package: "Swift-KV")])])
EOF
cp "$ROOT/Tools/ConsumerWitness/Sources/KVConsumerWitness/main.swift" "$BASE/core/Sources/Probe/main.swift"
sed 's/"KV", package:/"KVJSON", package:/' "$BASE/core/Package.swift" > "$BASE/negative/Package.swift"
echo 'import KVJSON' > "$BASE/negative/Sources/Probe/main.swift"
swift run --package-path "$BASE/core" --scratch-path "$BASE/core-build" --disable-dependency-cache -c release -Xswiftc -strict-concurrency=complete -Xswiftc -strict-memory-safety -Xswiftc -Werror -Xswiftc StrictMemorySafety Probe 2>&1 | tee "$BASE/core.log"
grep 'PASS KVConsumerWitness:' "$BASE/core.log"
git -C "$BASE/core-build/checkouts/Swift-KV" rev-parse HEAD HEAD^{tree} | tee "$BASE/core-checkout.log"
test "$(git -C "$BASE/core-build/checkouts/Swift-KV" rev-parse HEAD)" = "$REV"
test "$(git -C "$BASE/core-build/checkouts/Swift-KV" rev-parse HEAD^{tree})" = "$TREE"
set +e
swift build --package-path "$BASE/negative" --scratch-path "$BASE/negative-build" --disable-dependency-cache 2>&1 | tee "$BASE/negative.log"
rc=${PIPESTATUS[0]}
set -e
echo "exit=$rc"
test "$rc" != 0
grep -iE "product .*KVJSON.*not found.*Swift-KV" "$BASE/negative.log"
# Verify the actual rejected graph resolved the same HTTPS URI and commit.
test "$(git -C "$BASE/negative-build/checkouts/Swift-KV" rev-parse HEAD)" = "$REV"
python3 - "$BASE" <<'PY'
import hashlib,json,pathlib,sys
p=pathlib.Path(sys.argv[1])
for folder in ("core", "negative"):
    pins=json.loads((p/folder/"Package.resolved").read_text())["pins"]
    assert len(pins)==1 and pins[0]["location"]=="https://github.com/ThorFuchs/Swift-KV.git"
    assert pins[0]["state"]["revision"]=="468458449d6f92bfd7fec24d10967b7883878571"
    assert "Fetched https://github.com/ThorFuchs/Swift-KV.git" in (p/(folder+".log")).read_text()
files=[*p.glob("*.log"), p/"core/Package.swift", p/"core/Package.resolved", p/"negative/Package.swift", p/"negative/Package.resolved"]
receipt={"format":"swift-kv-k1-r2-remote-core-v1","transport":"HTTPS; no dependency cache","revision":"468458449d6f92bfd7fec24d10967b7883878571","tree":"b8088662187c1c8b5ef7883bbb30e64d1a12ff77","core":"PASS","kvjsonProductAtCoreRoot":"REJECTED as expected","adapterRemote":"HOLD","sha256":{str(f.relative_to(p)):hashlib.sha256(f.read_bytes()).hexdigest() for f in files}}
(p/"qualification.json").write_text(json.dumps(receipt,sort_keys=True,indent=2)+"\n")
print("PASS remote root positive and negative consumer")
PY
