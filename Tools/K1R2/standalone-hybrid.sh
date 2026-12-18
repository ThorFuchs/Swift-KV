#!/usr/bin/env bash
# Qualify the proposed standalone root with actual GitHub core/JSON dependencies.
# Standalone adapter is a disposable local Git SCM repo, not published remotely.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
BASE=${1:?new output directory required}
test ! -e "$BASE"
mkdir -p "$BASE/source" "$BASE/consumer/Sources/Probe"
BASE=$(cd "$BASE" && pwd)
swift --version | tee "$BASE/compiler.log"
grep -Eq 'Swift version 6\.4\.2([[:space:]]|$)' "$BASE/compiler.log"
cp "$ROOT/Tools/K1R2/StandalonePackage.swift.txt" "$BASE/source/Package.swift"
cp -R "$ROOT/Adapters/KVJSON/Sources" "$BASE/source/"
cp -R "$ROOT/Adapters/KVJSON/Tests" "$BASE/source/"
cp "$ROOT/LICENSE" "$BASE/source/LICENSE"
git init -b candidate "$BASE/source"
git -C "$BASE/source" add .
git -C "$BASE/source" -c user.name="Qualification Witness" -c user.email=witness@invalid commit -m "Disposable standalone root"
REV=$(git -C "$BASE/source" rev-parse HEAD)
git clone --bare --no-hardlinks "$BASE/source" "$BASE/Swift-KV-JSON.git"
flags=(-Xswiftc -strict-concurrency=complete -Xswiftc -strict-memory-safety -Xswiftc -Werror -Xswiftc StrictMemorySafety)
for mode in debug release; do
    swift test --package-path "$BASE/source" --scratch-path "$BASE/test-build" --disable-dependency-cache -c "$mode" "${flags[@]}" 2>&1 | tee "$BASE/test-$mode.log"
    grep -E 'Test run with 4 tests.*passed' "$BASE/test-$mode.log"
    grep -E 'Test run with 12 tests.*passed' "$BASE/test-$mode.log"
done
test "$(git -C "$BASE/test-build/checkouts/Swift-KV" rev-parse HEAD)" = 468458449d6f92bfd7fec24d10967b7883878571
test "$(git -C "$BASE/test-build/checkouts/Swift-JSON" rev-parse HEAD)" = 7ee839c95df0f92c93d22e9e26e04f82fd29e83f
cat > "$BASE/consumer/Package.swift" <<EOF
// swift-tools-version: 6.4
import PackageDescription
let package = Package(name: "Probe", dependencies: [
  .package(url: "https://github.com/ThorFuchs/Swift-KV.git", revision: "468458449d6f92bfd7fec24d10967b7883878571"),
  .package(url: "https://github.com/ThorFuchs/Swift-JSON.git", exact: "1.13.0"),
  .package(url: "file://$BASE/Swift-KV-JSON.git", revision: "$REV")
], targets: [.executableTarget(name: "Probe", dependencies: [
 .product(name: "KV", package: "Swift-KV"), .product(name: "JSON", package: "Swift-JSON"),
 .product(name: "KVJSON", package: "Swift-KV-JSON")
])], swiftLanguageModes: [.v6])
EOF
cp "$ROOT/Tools/K1R2/Consumer.swift" "$BASE/consumer/Sources/Probe/main.swift"
swift run --package-path "$BASE/consumer" --scratch-path "$BASE/consumer-build" --disable-dependency-cache -c release "${flags[@]}" Probe 2>&1 | tee "$BASE/consumer.log"
grep 'PASS K1R2:' "$BASE/consumer.log"
test "$(git -C "$BASE/consumer-build/checkouts/Swift-KV" rev-parse HEAD)" = 468458449d6f92bfd7fec24d10967b7883878571
test "$(git -C "$BASE/consumer-build/checkouts/Swift-JSON" rev-parse HEAD)" = 7ee839c95df0f92c93d22e9e26e04f82fd29e83f
test "$(git -C "$BASE/consumer-build/checkouts/Swift-KV-JSON" rev-parse HEAD)" = "$REV"
python3 - "$BASE" "$REV" <<'PY'
import hashlib,json,pathlib,sys
p=pathlib.Path(sys.argv[1])
expected={"swift-kv":"468458449d6f92bfd7fec24d10967b7883878571","swift-json":"7ee839c95df0f92c93d22e9e26e04f82fd29e83f","swift-kv-json":sys.argv[2]}
for name in ("source","consumer"):
    pins={x["identity"]:x for x in json.loads((p/name/"Package.resolved").read_text())["pins"]}
    assert set(pins)==(set(expected)-{"swift-kv-json"} if name=="source" else set(expected))
    for k,obj in pins.items():
        assert obj["state"]["revision"]==expected[k]
    assert pins["swift-json"]["state"]["version"]=="1.13.0"
    assert pins["swift-kv"]["location"]=="https://github.com/ThorFuchs/Swift-KV.git"
    assert pins["swift-json"]["location"]=="https://github.com/ThorFuchs/Swift-JSON.git"
files=[*p.glob("*.log"),p/"source/Package.swift",p/"source/Package.resolved",p/"consumer/Package.swift",p/"consumer/Package.resolved"]
receipt={"format":"swift-kv-k1-r2-hybrid-v1","transport":"disposable file:// KVJSON SCM; real HTTPS core and JSON; dependency cache disabled","pins":expected,"tests":{"debug":16,"release":16},"consumer":"PASS","status":"PASS hybrid qualification; standalone HTTPS publication HOLD","sha256":{str(x.relative_to(p)):hashlib.sha256(x.read_bytes()).hexdigest() for x in files}}
(p/"qualification.json").write_text(json.dumps(receipt,sort_keys=True,indent=2)+"\n")
print("PASS standalone package with actual remote core/JSON dependencies")
PY
