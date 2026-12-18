/// Presence is independent of the value. In particular, present(nil) is not missing.
public enum KVLookup<Value> {
    /// No association exists.
    case missing
    /// An association exists, including an optional nil or a JSON null value.
    case present(Value)
}

extension KVLookup: Sendable where Value: Sendable {}
extension KVLookup: Equatable where Value: Equatable {}

/// One exact key and its associated value, suitable for ordered enumeration/import.
public struct KVEntry<Value> {
    /// The validated key.
    public let key: KVKey
    /// The associated value.
    public let value: Value

    /// Constructs one association.
    public init(key: KVKey, value: Value) {
        self.key = key
        self.value = value
    }

    /// Constructs an association by validating a textual key.
    public init(key: String, value: Value) throws(KVError) {
        self.init(key: try KVKey(key), value: value)
    }
}

extension KVEntry: Sendable where Value: Sendable {}
extension KVEntry: Equatable where Value: Equatable {}
