/// A key/mapping contract violation. Descriptions contain no caller data.
public enum KVError: Error, Sendable, Equatable, CustomStringConvertible {
    /// An empty key.
    case emptyKey
    /// Invalid UTF-8 supplied to the byte initializer.
    case invalidUTF8
    /// A key contains U+0000.
    case nulInKey
    /// A key exceeds the applicable byte ceiling.
    case keyTooLong(maximum: Int)
    /// A limit configuration is negative or outside the supported key ceiling.
    case invalidLimits
    /// An association already exists for an insertion key.
    case duplicateKey
    /// No association exists for a replacement key.
    case missingKey
    /// Inserting a new association would exceed the map's entry limit.
    case entryLimitExceeded(maximum: Int)

    /// A data-free description of the failure.
    public var description: String {
        switch self {
        case .emptyKey: "A KV key must not be empty"
        case .invalidUTF8: "A KV key must contain valid UTF-8"
        case .nulInKey: "A KV key must not contain NUL"
        case .keyTooLong(let maximum): "KV key exceeds \(maximum) UTF-8 bytes"
        case .invalidLimits: "Invalid KV limits"
        case .duplicateKey: "The KV key already exists"
        case .missingKey: "The KV key does not exist"
        case .entryLimitExceeded(let maximum): "KV entry limit exceeded: \(maximum)"
        }
    }
}
