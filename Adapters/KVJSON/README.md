# KVJSON — experimental adapter

Separate SwiftPM manifest: exact Swift-JSON 1.13.0 and local KV root.
The root package is unchanged and remains dependency-free. The nested manifest
is currently intended for repo-local development/consumer qualification;
standalone distribution is not admitted.

```sh
swift test --package-path Adapters/KVJSON
python3 -B Adapters/KVJSON/Tools/qualify.py --output-dir .qualification/k1/replay
```

- [Wire contract](../../Specification/KV-K1-JSON.md)
- [DocC](Sources/KVJSON/KVJSON.docc/KVJSON.md)
- [Independent consumer](Examples/KVJSONConsumerWitness/Sources/KVJSONConsumerWitness/main.swift)
- [Qualification](../../Evidence/K1/R1/README.md)

Actual codec API: `KVJSONCodec(mapLimits:jsonLimits:)`, `encode(_:) -> [UInt8]`,
`decode(_: [UInt8])`, `decode(_: String)`. All domain failures use
`KVJSONError`. No implicit Codable contract or database interaction.
