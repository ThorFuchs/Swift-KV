import KV

let nfc = try KVKey("é")
let nfd = try KVKey("e\u{301}")
let absent = try KVKey("missing")
var map = KVMap<Int?>(limits: try KVLimits(maximumEntries: 2))
try map.insert(nil, for: nfc)
try map.insert(42, for: nfd)
precondition(map.count == 2)
precondition(map.lookup(nfc) == .present(nil))
precondition(map.lookup(nfd) == .present(42))
precondition(map.lookup(absent) == .missing)
precondition(map.keysInUTF8Order() == [nfd, nfc])
do {
    try map.insert(7, for: nfc)
    fatalError("duplicate must fail")
} catch KVError.duplicateKey {}
do {
    try map.insert(7, for: absent)
    fatalError("limit must fail")
} catch KVError.entryLimitExceeded(maximum: 2) {}
precondition(map.remove(nfc) == .present(nil))
precondition(map.lookup(nfc) == .missing)
do {
    _ = try KVKey(utf8: [0xC0, 0xAF])
    fatalError("invalid UTF-8 must fail")
} catch KVError.invalidUTF8 {}
let textLookup = try map["e\u{301}"]
precondition(textLookup == .present(42))
precondition(map[nfd] == textLookup)
try map.insert(nil, for: "é")
precondition(map[nfc] == .present(nil))
let previous = try map.remove("é")
precondition(previous == .present(nil))
let imported = try KVMap(entries: [KVEntry(key: "x", value: nil as Int?)])
let importedValue = try imported["x"]
precondition(importedValue == .present(nil))
print("PASS KVConsumerWitness: byte identity, present nil, ordering, mutations and limits")
