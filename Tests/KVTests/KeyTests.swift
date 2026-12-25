import Foundation
import KV
import Testing

private struct KeyVector: Decodable, Sendable {
    let id: String
    let bytes: [UInt8]
    let accepted: Bool
    let error: String?
}

@Test func portableByteVectors() throws {
    let url = try #require(Bundle.module.url(forResource: "key-vectors", withExtension: "json", subdirectory: "Fixtures"))
    let vectors = try JSONDecoder().decode([KeyVector].self, from: Data(contentsOf: url))
    #expect(vectors.count == 17)
    for vector in vectors {
        do {
            let key = try KVKey(utf8: vector.bytes)
            #expect(vector.accepted, Comment(rawValue: vector.id))
            #expect(key.utf8 == vector.bytes)
            #expect(Array(key.string.utf8) == vector.bytes)
            #expect(try KVKey(key.string) == key)
        } catch {
            #expect(!vector.accepted)
            switch vector.error {
            case "empty": #expect(error == .emptyKey)
            case "nul": #expect(error == .nulInKey)
            case "utf8": #expect(error == .invalidUTF8)
            default: Issue.record("unexpected vector disposition")
            }
        }
    }
}

@Test func exactUnicodeAndCaseIdentity() throws {
    let a = try KVKey("é")
    let b = try KVKey("e\u{301}")
    #expect(a.string == b.string) // Swift canonical equivalence is not KV equality.
    #expect(a != b)
    #expect(Set([a, b]).count == 2)
    #expect(try KVKey("A") != KVKey("a"))
    #expect(try KVKey("01") != KVKey("1"))
    #expect(try KVKey("/a") != KVKey("a"))
    #expect(try KVKey(utf8: a.utf8) == a)
}

@Test func keyBoundsAreUTF8Bytes() throws {
    let n = KVKey.maximumUTF8Bytes
    #expect(try KVKey(String(repeating: "a", count: n)).utf8.count == n)
    #expect(try KVKey(String(repeating: "🦊", count: n/4)).utf8.count == n)
    #expect(throws: KVError.keyTooLong(maximum: n)) { try KVKey(String(repeating: "a", count: n + 1)) }
    #expect(throws: KVError.keyTooLong(maximum: n)) { try KVKey(utf8: Array(repeating: 255, count: n + 1)) }
    #expect(throws: KVError.emptyKey) { try KVKey("") }
    #expect(throws: KVError.nulInKey) { try KVKey("a\u{0}b") }
}

@Test func unsignedByteOrderingAndPrefixes() throws {
    let keys = try ["é", "a", "ab", "A", "e\u{301}", "🦊", "a/", "01"].map { try KVKey($0) }
    let ordered = keys.sorted()
    #expect(ordered.map(\.utf8) == [[48,49],[65],[97],[97,47],[97,98],[101,204,129],[195,169],[240,159,166,138]])
}

@Test func hashingCoversEveryByteAtEveryLength() throws {
    // The hasher reads eight bytes at a time, so lengths around that matter.
    for length in 1...33 {
        let bytes = (0..<length).map { UInt8(ascii: "a") + UInt8($0 % 26) }
        let key = try KVKey(utf8: bytes)
        #expect(key.hashValue == (try KVKey(String(decoding: bytes, as: UTF8.self))).hashValue)
        var seen: Set<KVKey> = [key]
        for position in 0..<length {
            var changed = bytes
            changed[position] = UInt8(ascii: "~")
            let other = try KVKey(utf8: changed)
            #expect(other.hashValue != key.hashValue, "length \(length), byte \(position)")
            seen.insert(other)
        }
        seen.insert(try KVKey(utf8: bytes + [UInt8(ascii: "a")]))
        #expect(seen.count == length + 2)
    }
}
