import KV
import Testing

@Test func explicitMutationContract() throws {
    let key = try KVKey("id")
    var map = KVMap<Int>()
    #expect(map.isEmpty)
    #expect(map.lookup(key) == .missing)
    #expect(!map.contains(key))
    #expect(throws: KVError.missingKey) { try map.replace(1, for: key) }
    try map.insert(1, for: key)
    #expect(map.count == 1)
    #expect(throws: KVError.duplicateKey) { try map.insert(2, for: key) }
    #expect(map.lookup(key) == .present(1))
    #expect(try map.replace(3, for: key) == 1)
    #expect(try map.put(4, for: key) == .present(3))
    #expect(map.remove(key) == .present(4))
    #expect(map.remove(key) == .missing)
    #expect(try map.put(5, for: key) == .missing)
    #expect(map.lookup(key) == .present(5))
}

@Test func presenceIsIndependentOfOptionalValue() throws {
    let key = try KVKey("nullable")
    var map = KVMap<Int?>()
    #expect(map.lookup(key) == .missing)
    try map.insert(nil, for: key)
    #expect(map.contains(key))
    #expect(map.count == 1)
    #expect(map.lookup(key) == .present(nil))
    #expect(throws: KVError.duplicateKey) { try map.insert(nil, for: key) }
    #expect(try map.replace(3, for: key) == nil)
    #expect(try map.put(nil, for: key) == .present(3))
    #expect(map.remove(key) == .present(nil))
    #expect(map.lookup(key) == .missing)
}

@Test func exactKeysRetainSeparateAssociations() throws {
    let nfc = try KVKey("é")
    let nfd = try KVKey("e\u{301}")
    let lower = try KVKey("a")
    let upper = try KVKey("A")
    var map = KVMap<String>()
    try map.insert("NFC", for: nfc)
    try map.insert("NFD", for: nfd)
    try map.insert("", for: lower)
    try map.insert("upper", for: upper)
    #expect(map.lookup(lower) == .present(""))
    #expect(map.lookup(nfc) == .present("NFC"))
    #expect(map.lookup(nfd) == .present("NFD"))
    #expect(map.keysInUTF8Order() == [upper, lower, nfd, nfc])
    #expect(map.entriesInUTF8Order().map(\.value) == ["upper", "", "NFD", "NFC"])
}

@Test func duplicateImportsDoNotProduceAMap() throws {
    let a = try KVKey("a")
    let b = try KVKey("b")
    let entries = [KVEntry(key: a, value: nil as Int?), KVEntry(key: b, value: 1)]
    let imported = try KVMap(entries: entries)
    #expect(imported.lookup(a) == .present(nil))
    #expect(imported.entriesInUTF8Order() == entries)
    #expect(throws: KVError.duplicateKey) {
        try KVMap(entries: entries + [KVEntry(key: a, value: 2)])
    }
}

@Test func capacityAndKeyProfileAreCheckedBeforeMutation() throws {
    let a = try KVKey("a")
    let b = try KVKey("b")
    let long = try KVKey("aa")
    let profile = try KVLimits(maximumEntries: 1, maximumKeyBytes: 1)
    var map = KVMap<Int>(limits: profile)
    #expect(throws: KVError.keyTooLong(maximum: 1)) { try map.put(1, for: long) }
    #expect(map.isEmpty)
    try map.insert(1, for: a)
    #expect(throws: KVError.duplicateKey) { try map.insert(3, for: a) }
    #expect(throws: KVError.entryLimitExceeded(maximum: 1)) { try map.insert(2, for: b) }
    #expect(throws: KVError.entryLimitExceeded(maximum: 1)) { try map.put(2, for: b) }
    #expect(map.lookup(a) == .present(1))
    #expect(try map.put(5, for: a) == .present(1))
    #expect(try map.replace(6, for: a) == 5)
    #expect(map.remove(a) == .present(6))
    try map.insert(3, for: b)
    #expect(map.count == 1)
    let emptyProfile = try KVLimits(maximumEntries: 0)
    var empty = KVMap<Int>(limits: emptyProfile)
    #expect(throws: KVError.entryLimitExceeded(maximum: 0)) { try empty.insert(1, for: a) }
    #expect(throws: KVError.invalidLimits) { try KVLimits(maximumEntries: -1) }
    #expect(throws: KVError.invalidLimits) { try KVLimits(maximumEntries: 1, maximumKeyBytes: 0) }
    #expect(throws: KVError.invalidLimits) { try KVLimits(maximumEntries: 1, maximumKeyBytes: KVKey.maximumUTF8Bytes + 1) }
    #expect(throws: KVError.entryLimitExceeded(maximum: 1)) {
        try KVMap(entries: [KVEntry(key: a, value: 1), KVEntry(key: b, value: 2)], limits: profile)
    }
}

@Test func valueSemanticsAndConditionalSendability() async throws {
    let a = try KVKey("a")
    var map = KVMap<[UInt8]>()
    try map.insert([0,255], for: a)
    let snapshot = map
    try map.replace([], for: a)
    #expect(snapshot.lookup(a) == .present([0,255]))
    #expect(map.lookup(a) == .present([]))
    let copy = await Task { snapshot.lookup(a) }.value
    #expect(copy == .present([0,255]))
}

@Test func overwritingLeavesCopiesAndOtherEntriesAlone() throws {
    let keys = try (0..<100).map { try KVKey("key-\($0)") }
    let original = try KVMap<Int?>(entries: keys.enumerated().map { KVEntry(key: $1, value: $0) })
    var changed = original
    #expect(try changed.replace(nil, for: keys[3]) == 3)
    #expect(try changed.put(-1, for: keys[3]) == .present(nil))
    #expect(try changed.put(nil, for: keys[4]) == .present(4))
    #expect(changed.count == 100)
    for (index, key) in keys.enumerated() {
        #expect(original[key] == .present(index))
        let expected: Int? = switch index { case 3: -1; case 4: nil; default: index }
        #expect(changed[key] == .present(expected))
    }
}
