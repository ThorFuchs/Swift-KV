/// A validated, byte-exact UTF-8 key. It is not a path or a numeric index.
///
/// Equality and hashing use the stored bytes, not Swift String's canonical
/// equivalence. Comparison is unsigned lexicographic UTF-8 order.
public struct KVKey: Sendable, Hashable, Comparable {
    /// K0's provisional hard key construction ceiling, in bytes.
    public static let maximumUTF8Bytes = 4_096

    private let storage: [UInt8]

    /// The original UTF-8 bytes, without normalization.
    public var utf8: [UInt8] { storage }

    /// The original Unicode string. Its Swift equality is not KV key equality.
    public var string: String { String(decoding: storage, as: UTF8.self) }

    /// Validates a string's original UTF-8 representation.
    public init(_ string: String) throws(KVError) {
        try Self.checkLength(string.utf8.count)
        guard !string.utf8.contains(0) else { throw .nulInKey }
        storage = Array(string.utf8)
    }

    /// Validates raw bytes without lossy replacement of malformed UTF-8.
    public init(utf8 bytes: [UInt8]) throws(KVError) {
        try Self.checkLength(bytes.count)
        guard String(validating: bytes, as: UTF8.self) != nil else { throw .invalidUTF8 }
        guard !bytes.contains(0) else { throw .nulInKey }
        storage = bytes
    }

    private static func checkLength(_ count: Int) throws(KVError) {
        guard count > 0 else { throw .emptyKey }
        guard count <= maximumUTF8Bytes else { throw .keyTooLong(maximum: maximumUTF8Bytes) }
    }

    /// Compares the exact UTF-8 byte sequences.
    public static func == (lhs: Self, rhs: Self) -> Bool { lhs.storage == rhs.storage }

    /// Hashes the exact UTF-8 bytes; hash values are not portable identities.
    public func hash(into hasher: inout Hasher) {
        // Eight bytes at a time: Array would feed the hasher byte by byte.
        hasher.combine(storage.count)
        var index = 0
        while storage.count - index >= 8 {
            var word: UInt64 = 0
            for offset in 0..<8 {
                word |= UInt64(storage[index + offset]) << UInt64(8 * offset)
            }
            hasher.combine(word)
            index += 8
        }
        guard index < storage.count else { return }
        var rest: UInt64 = 0
        while index < storage.count {
            rest = rest << 8 | UInt64(storage[index])
            index += 1
        }
        hasher.combine(rest)
    }

    /// Compares unsigned bytes lexicographically, with a shorter prefix first.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.storage.lexicographicallyPrecedes(rhs.storage)
    }
}
