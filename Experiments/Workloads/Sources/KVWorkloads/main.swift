// Repeatable workloads for KVMap, next to a plain [String: Int] as a reference.
// Every measured step checks its result, so a wrong answer stops the run.
import KV

#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#elseif canImport(WASILibc)
import WASILibc
#endif

/// Fixed-seed generator, so every run uses the same order.
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum KeyShape: String, CaseIterable {
    /// 19 ASCII bytes with a shared prefix.
    case short
    /// 37 bytes with two-byte and four-byte scalars.
    case unicode
    /// 256 ASCII bytes that differ only at the end.
    case long

    func text(_ number: Int) -> String {
        let digits = String(number)
        let padded = String(repeating: "0", count: 8 - digits.utf8.count) + digits
        return switch self {
        case .short: "user/\(padded)/theme"
        case .unicode: "größe/🗂️/\(padded)/überschrift"
        case .long: String(repeating: "segment/", count: 31) + padded
        }
    }
}

/// Peak resident memory of the process in bytes, or nil where the platform has none.
func peakMemory() -> Int? {
    #if canImport(Darwin)
    var usage = rusage()
    unsafe getrusage(RUSAGE_SELF, &usage)
    return Int(usage.ru_maxrss)
    #elseif canImport(Glibc)
    var usage = rusage()
    unsafe getrusage(__rusage_who_t(RUSAGE_SELF.rawValue), &usage)
    return Int(usage.ru_maxrss) * 1024
    #else
    return nil
    #endif
}

func check(_ condition: Bool, _ message: String) {
    guard condition else { fatalError(message) }
}

struct Measurement {
    let name: String
    let operations: Int
    let nanoseconds: [Double]
}

/// Runs `body` once unmeasured and then `rounds` times.
/// `prepare` runs outside the measured time.
func measure<Input>(
    _ name: String, operations: Int, rounds: Int,
    prepare: () throws -> Input, body: (inout Input) throws -> Void
) rethrows -> Measurement {
    let clock = ContinuousClock()
    var samples: [Double] = []
    for round in 0...rounds {
        var input = try prepare()
        let start = clock.now
        try body(&input)
        let elapsed = start.duration(to: clock.now)
        if round > 0 {
            let total = Double(elapsed.components.seconds) * 1e9
                + Double(elapsed.components.attoseconds) / 1e9
            samples.append(total / Double(operations))
        }
    }
    return Measurement(name: name, operations: operations, nanoseconds: samples.sorted())
}

func timings(_ shape: KeyShape, count: Int, rounds: Int) throws -> [Measurement] {
    var generator = SplitMix64(state: 66)
    let texts = (0..<count).map(shape.text).shuffled(using: &generator)
    let bytes = texts.map { Array($0.utf8) }
    let keys = try texts.map { try KVKey($0) }
    let absent = try (count..<(2 * count)).map { try KVKey(shape.text($0)) }
    let entries = keys.enumerated().map { KVEntry(key: $1, value: $0) }
    let limits = try KVLimits(maximumEntries: count)
    let map = try KVMap(entries: entries, limits: limits)
    let order = Array(0..<count).shuffled(using: &generator)
    var reference: [String: Int] = [:]
    for (index, text) in texts.enumerated() { reference[text] = index }
    check(map.count == count && reference.count == count, "keys must be distinct")

    var results: [Measurement] = []
    func run<Input>(_ name: String, _ operations: Int, _ prepare: () throws -> Input,
                    _ body: (inout Input) throws -> Void) rethrows {
        results.append(try measure(name, operations: operations, rounds: rounds,
                                   prepare: prepare, body: body))
    }

    try run("key from String", count, { }) { _ in
        var total = 0
        for text in texts { total &+= try KVKey(text).utf8.count }
        check(total == bytes.reduce(0) { $0 + $1.count }, "key bytes")
    }
    try run("key from bytes", count, { }) { _ in
        var total = 0
        for value in bytes { total &+= try KVKey(utf8: value).utf8.count }
        check(total == bytes.reduce(0) { $0 + $1.count }, "key bytes")
    }
    run("hash key", count, { }) { _ in
        var mixed = 0
        for key in keys { mixed ^= key.hashValue }
        check(mixed != 0, "hash")
    }
    run("reference: hash String", count, { }) { _ in
        var mixed = 0
        for text in texts { mixed ^= text.hashValue }
        check(mixed != 0, "hash")
    }
    try run("import", count, { }) { _ in
        check(try KVMap(entries: entries, limits: limits).count == count, "import")
    }
    run("reference: build [String: Int]", count, { }) { _ in
        var built: [String: Int] = [:]
        for (index, text) in texts.enumerated() where built[text] == nil { built[text] = index }
        check(built.count == count, "reference build")
    }
    run("lookup, present", count, { }) { _ in
        for index in order { check(map.lookup(keys[index]) == .present(index), "lookup") }
    }
    run("reference: lookup, present", count, { }) { _ in
        for index in order { check(reference[texts[index]] == index, "reference lookup") }
    }
    run("lookup, missing", count, { }) { _ in
        for key in absent { check(map.lookup(key) == .missing, "missing") }
    }
    try run("lookup by String", count, { }) { _ in
        for index in order { check(try map.lookup(texts[index]) == .present(index), "text lookup") }
    }
    // `prepare` makes the map unique by one mutation, so copying is not measured here.
    func uniqueMap() throws -> KVMap<Int> {
        var copy = map
        try copy.replace(0, for: keys[0])
        return copy
    }
    try run("replace", count, uniqueMap) { copy in
        for index in order { _ = try copy.replace(index + 1, for: keys[index]) }
        check(copy.lookup(keys[order[0]]) == .present(order[0] + 1), "replace")
    }
    try run("put, present", count, uniqueMap) { copy in
        for index in order { _ = try copy.put(index + 1, for: keys[index]) }
        check(copy.count == count, "put")
    }
    try run("remove and insert", count, uniqueMap) { copy in
        for index in order {
            _ = copy.remove(keys[index])
            try copy.insert(index, for: keys[index])
        }
        check(copy.count == count, "remove and insert")
    }
    try run("first change of a copy, per entry", count, { map }) { copy in
        try copy.replace(-1, for: keys[0])
        check(map.lookup(keys[0]) == .present(0), "copies are independent")
    }
    run("sorted keys", count, { }) { _ in
        let sorted = map.keysInUTF8Order()
        check(sorted.count == count && sorted[0] < sorted[count - 1], "sorted keys")
    }
    run("sorted entries", count, { }) { _ in
        let sorted = map.entriesInUTF8Order()
        check(sorted.count == count && sorted[0].key < sorted[count - 1].key, "sorted entries")
    }
    run("reference: sorted by UTF-8", count, { }) { _ in
        let sorted = reference.sorted { $0.key.utf8.lexicographicallyPrecedes($1.key.utf8) }
        check(sorted.count == count, "reference sort")
    }
    try run("refuse entry over the limit", count, uniqueMap) { copy in
        for key in absent {
            do {
                try copy.insert(0, for: key)
                fatalError("the limit must refuse")
            } catch KVError.entryLimitExceeded { }
        }
        check(copy.count == count, "refused entries change nothing")
    }
    let oversized = String(repeating: "x", count: 1 << 20)
    try run("refuse a 1 MiB key", count, { }) { _ in
        for _ in 0..<count {
            do {
                _ = try KVKey(oversized)
                fatalError("the length must refuse")
            } catch KVError.keyTooLong(maximum: KVKey.maximumUTF8Bytes) { }
        }
    }
    return results
}

/// Memory needs a process of its own, because only the peak is observable.
func memory(_ kind: String, _ shape: KeyShape, count: Int) throws {
    let before = peakMemory()
    var held = 0
    switch kind {
    case "map":
        var map = KVMap<Int>(limits: try KVLimits(maximumEntries: count))
        for number in 0..<count { try map.insert(number, for: shape.text(number)) }
        held = map.count
        report(kind, shape, count, before)
        withExtendedLifetime(map) { }
    case "sorted":
        var map = KVMap<Int>(limits: try KVLimits(maximumEntries: count))
        for number in 0..<count { try map.insert(number, for: shape.text(number)) }
        let entries = map.entriesInUTF8Order()
        held = entries.count
        report(kind, shape, count, before)
        withExtendedLifetime((map, entries)) { }
    case "reference":
        var map: [String: Int] = [:]
        for number in 0..<count { map[shape.text(number)] = number }
        held = map.count
        report(kind, shape, count, before)
        withExtendedLifetime(map) { }
    default: fatalError("unknown memory kind")
    }
    check(held == count, "held entries")
}

func report(_ kind: String, _ shape: KeyShape, _ count: Int, _ before: Int?) {
    let added = peakMemory().flatMap { after in before.map { after - $0 } }
    print(#"{"kind":"memory","holds":"\#(kind)","keys":"\#(shape.rawValue)","entries":\#(count),"#
        + #""keyBytes":\#(shape.text(0).utf8.count),"addedPeakBytes":\#(added.map(String.init) ?? "null")}"#)
}

let arguments = CommandLine.arguments.dropFirst()
guard let mode = arguments.first,
      let shape = arguments.dropFirst().first.flatMap(KeyShape.init),
      let count = arguments.dropFirst(2).first.flatMap(Int.init), count > 1, count <= 10_000_000 else {
    fatalError("usage: KVWorkloads time|map|sorted|reference short|unicode|long <entries> [rounds]")
}
if mode == "time" {
    let rounds = arguments.dropFirst(3).first.flatMap(Int.init) ?? 5
    check(rounds > 0, "at least one round")
    for result in try timings(shape, count: count, rounds: rounds) {
        let samples = result.nanoseconds.map { String(($0 * 10).rounded() / 10) }
        print(#"{"kind":"time","name":"\#(result.name)","keys":"\#(shape.rawValue)","entries":\#(count),"#
            + #""keyBytes":\#(shape.text(0).utf8.count),"operations":\#(result.operations),"#
            + #""nanosecondsPerOperation":[\#(samples.joined(separator: ","))]}"#)
    }
} else {
    try memory(mode, shape, count: count)
}
