import KV
import Testing

@Test func textualAndValidatedKeySurfacesAgree() throws {
    let nfc = try KVKey("é")
    let nfd = try KVKey("e\u{301}")
    var map = KVMap<Int?>()
    try map.insert(nil, for: "é")
    #expect(map[nfc] == .present(nil))
    let absent = try map["e\u{301}"]
    #expect(absent == .missing)
    try map.put(42, for: "e\u{301}")
    #expect(map[nfd] == .present(42))
    #expect(try map.contains("é"))
    #expect(try map.lookup("é") == .present(nil))
    #expect(try map.replace(nil, for: "e\u{301}") == 42)
    #expect(try map.remove("é") == .present(nil))
    #expect(map[nfc] == .missing)
    #expect(map[nfd] == .present(nil))
}

@Test func textualSurfaceDoesNotBypassValidation() throws {
    var map = KVMap<Int>()
    try map.insert(1, for: "valid")
    #expect(throws: KVError.emptyKey) { _ = try map[""] }
    #expect(throws: KVError.nulInKey) { try map.contains("x\0") }
    #expect(throws: KVError.emptyKey) { try map.lookup("") }
    #expect(throws: KVError.emptyKey) { try map.insert(7, for: "") }
    #expect(throws: KVError.emptyKey) { try map.replace(7, for: "") }
    #expect(throws: KVError.emptyKey) { try map.put(7, for: "") }
    #expect(throws: KVError.emptyKey) { try map.remove("") }
    #expect(throws: KVError.duplicateKey) { try map.insert(7, for: "valid") }
    #expect(map.count == 1)
    #expect(try map["valid"] == .present(1))
    #expect(throws: KVError.nulInKey) { try KVEntry(key: "x\0", value: 1) }
}
@Test func declarativeEntryImportPreservesExactKeys() throws {
    let map = try KVMap(entries: [
        KVEntry(key: "é", value: nil as Int?),
        KVEntry(key: "e\u{301}", value: 2)
    ])
    #expect(map.count == 2)
    #expect(try map["é"] == .present(nil))
    #expect(try map["e\u{301}"] == .present(2))
    #expect(throws: KVError.duplicateKey) {
        try KVMap(entries: [
            KVEntry(key: "é", value: nil as Int?),
            KVEntry(key: "é", value: 2)
        ])
    }
}

@Test func typedThrowsAtTextBoundary() throws {
    // All key-validation paths have the same compile-time error type.
    func inspect(_ map: KVMap<Int>, _ key: String) throws(KVError) -> KVLookup<Int> {
        try map[key]
    }
    #expect(try inspect(KVMap<Int>(), "missing") == .missing)
    #expect(throws: KVError.emptyKey) { try inspect(KVMap<Int>(), "") }
}
