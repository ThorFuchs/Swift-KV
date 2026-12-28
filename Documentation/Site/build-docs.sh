#!/bin/sh
# Builds the DocC archive for the website with the toolchain's own docc, so the package
# needs no plugin. Any DocC warning fails the build. Run it from the package root.
# Output: .build/docs/KV.doccarchive
set -eu
DOCC="${DOCC:-$(command -v docc || xcrun --find docc)}"
rm -rf .build/docs
swift package --scratch-path .build/docs/build dump-symbol-graph --minimum-access-level public
mkdir -p .build/docs/symbols
find .build/docs/build -path '*symbolgraph*' -name 'KV.symbols.json' -exec cp {} .build/docs/symbols/ \; -quit
"$DOCC" convert Sources/KV/KV.docc \
  --fallback-display-name KV \
  --fallback-bundle-identifier org.swift-kv.KV \
  --additional-symbol-graph-dir .build/docs/symbols \
  --warnings-as-errors \
  --output-path .build/docs/KV.doccarchive
