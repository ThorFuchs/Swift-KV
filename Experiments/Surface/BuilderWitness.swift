import KV

// Experiment only. This builder is consumer-side, not exposed by KV.
@resultBuilder
enum EntryBuilder<Value> {
    static func buildExpression(_ entry: KVEntry<Value>) -> [KVEntry<Value>] { [entry] }
    static func buildBlock(_ components: [KVEntry<Value>]...) -> [KVEntry<Value>] {
        components.flatMap { $0 }
    }
    static func buildOptional(_ component: [KVEntry<Value>]?) -> [KVEntry<Value>] {
        component ?? []
    }
    static func buildEither(first: [KVEntry<Value>]) -> [KVEntry<Value>] { first }
    static func buildEither(second: [KVEntry<Value>]) -> [KVEntry<Value>] { second }
    static func buildArray(_ components: [[KVEntry<Value>]]) -> [KVEntry<Value>] {
        components.flatMap { $0 }
    }
}
func makeMap<Value>(
    _ type: Value.Type,
    limits: KVLimits = .default,
    @EntryBuilder<Value> entries: () throws(KVError) -> [KVEntry<Value>]
) throws(KVError) -> KVMap<Value> {
    try KVMap(entries: entries(), limits: limits)
}

@main
struct Witness {
    static func main() throws {
        let condition = true
        let actual = try makeMap(Int?.self) { () throws(KVError) in
            try KVEntry(key: "é", value: nil)
            try KVEntry(key: "e\u{301}", value: 42)
            if condition {
                try KVEntry(key: "optional", value: 7)
            }
            if condition {
                try KVEntry(key: "branch", value: 8)
            } else {
                try KVEntry(key: "other", value: 9)
            }
            for i in 0..<3 {
                try KVEntry(key: "item-\(i)", value: i)
            }
        }
        let expected = try KVMap(entries: [
            KVEntry(key: "é", value: nil as Int?),
            KVEntry(key: "e\u{301}", value: 42),
            KVEntry(key: "optional", value: 7),
            KVEntry(key: "branch", value: 8),
            KVEntry(key: "item-0", value: 0),
            KVEntry(key: "item-1", value: 1),
            KVEntry(key: "item-2", value: 2)
        ])
        precondition(actual.entriesInUTF8Order() == expected.entriesInUTF8Order())
        do {
            _ = try makeMap(Int?.self) { () throws(KVError) in
                try KVEntry(key: "duplicate", value: nil)
                try KVEntry(key: "duplicate", value: 2)
            }
            fatalError("duplicate must fail")
        } catch KVError.duplicateKey {}
        do {
            _ = try makeMap(Int.self, limits: KVLimits(maximumEntries: 1)) { () throws(KVError) in
                try KVEntry(key: "a", value: 1)
                try KVEntry(key: "b", value: 2)
            }
            fatalError("limit must fail")
        } catch KVError.entryLimitExceeded(maximum: 1) {}
        print("PASS declarative construction equals sequence import; duplicate and capacity rejected")
    }
}
