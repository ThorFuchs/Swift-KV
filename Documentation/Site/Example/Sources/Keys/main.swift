import KV

// Both look like "é". One is a single character,
// the other an "e" with an accent added to it.
let names = ["\u{E9}", "e\u{301}"]

var dictionary: [String: Int] = [:]
var map = KVMap<Int>()
for (number, name) in names.enumerated() {
    dictionary[name] = number
    try map.insert(number, for: name)
}
print("dictionary: \(dictionary.count) entry")
print("KVMap: \(map.count) entries")

// The order depends only on the bytes, so it is
// the same in every run and on every platform.
for name in ["b", "B", "10", "9"] {
    try map.insert(0, for: name)
}
for key in map.keysInUTF8Order() {
    print(key.string, key.utf8)
}
