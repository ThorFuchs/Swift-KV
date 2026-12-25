/// A finite mapping of exact keys to generic values, with explicit mutations.
///
/// The map has value semantics for its associations. It does not recursively
/// copy reference-typed values, provide concurrent mutation, or own persistence.
public struct KVMap<Value> {
    private var storage: [KVKey: Value] = [:]

    /// The fixed resource profile of this mapping.
    public let limits: KVLimits

    /// Creates an empty map with a validated profile.
    public init(limits: KVLimits = .default) { self.limits = limits }

    /// Imports a finite sequence, rejecting duplicate keys and limit violations.
    /// A failed construction returns no partially populated map.
    public init<S: Sequence>(entries: S, limits: KVLimits = .default) throws(KVError)
        where S.Element == KVEntry<Value> {
        self.init(limits: limits)
        for entry in entries {
            try insert(entry.value, for: entry.key)
        }
    }

    /// Number of present associations, including present nil/null.
    public var count: Int { storage.count }

    /// Whether the map has no associations.
    public var isEmpty: Bool { storage.isEmpty }

    /// Tests presence of a key, not the truthiness or nullness of its value.
    public func contains(_ key: KVKey) -> Bool { storage.index(forKey: key) != nil }

    /// Returns missing or present, without losing an optional nil value.
    public func lookup(_ key: KVKey) -> KVLookup<Value> {
        switch storage[key] {
        case .none: .missing
        case .some(let value): .present(value)
        }
    }

    /// Adds a new association. A duplicate leaves the mapping unchanged.
    public mutating func insert(_ value: Value, for key: KVKey) throws(KVError) {
        try checkKey(key)
        guard !contains(key) else { throw .duplicateKey }
        try checkCapacity()
        storage.updateValue(value, forKey: key)
    }

    /// Replaces a present association and returns its previous value.
    /// An absent key leaves the mapping unchanged.
    @discardableResult
    public mutating func replace(_ value: Value, for key: KVKey) throws(KVError) -> Value {
        try checkKey(key)
        guard let index = storage.index(forKey: key) else { throw .missingKey }
        let previous = storage.values[index]
        storage.values[index] = value
        return previous
    }

    /// Explicit upsert. Returns previous presence and value, if any.
    @discardableResult
    public mutating func put(_ value: Value, for key: KVKey) throws(KVError) -> KVLookup<Value> {
        try checkKey(key)
        if let index = storage.index(forKey: key) {
            let previous = storage.values[index]
            storage.values[index] = value
            return .present(previous)
        }
        try checkCapacity()
        storage.updateValue(value, forKey: key)
        return .missing
    }

    /// Explicit removal. Removing an absent key is a no-op returning .missing.
    @discardableResult
    public mutating func remove(_ key: KVKey) -> KVLookup<Value> {
        switch storage.removeValue(forKey: key) {
        case .none: .missing
        case .some(let value): .present(value)
        }
    }

    /// Returns a snapshot of keys sorted by unsigned UTF-8 bytes.
    public func keysInUTF8Order() -> [KVKey] { storage.keys.sorted() }

    /// Returns an association snapshot in explicit unsigned UTF-8 key order.
    public func entriesInUTF8Order() -> [KVEntry<Value>] {
        storage.map { KVEntry(key: $0.key, value: $0.value) }.sorted { $0.key < $1.key }
    }

    /// Reads an association using an already validated key.
    ///
    /// The subscript is deliberately read-only; a present nil is not a deletion.
    public subscript(key: KVKey) -> KVLookup<Value> { lookup(key) }

    /// Validates a textual key before reading an association.
    public subscript(key: String) -> KVLookup<Value> {
        get throws(KVError) { try lookup(key) }
    }

    /// Validates and tests a textual key, preserving exact UTF-8 identity.
    public func contains(_ key: String) throws(KVError) -> Bool {
        contains(try KVKey(key))
    }

    /// Validates a textual key before looking up presence and value.
    public func lookup(_ key: String) throws(KVError) -> KVLookup<Value> {
        lookup(try KVKey(key))
    }

    /// Validates a textual key and delegates to the explicit insertion contract.
    public mutating func insert(_ value: Value, for key: String) throws(KVError) {
        try insert(value, for: KVKey(key))
    }

    /// Validates a textual key and delegates to the explicit replacement contract.
    @discardableResult
    public mutating func replace(_ value: Value, for key: String) throws(KVError) -> Value {
        try replace(value, for: KVKey(key))
    }

    /// Validates a textual key and delegates to the explicit upsert contract.
    @discardableResult
    public mutating func put(_ value: Value, for key: String) throws(KVError) -> KVLookup<Value> {
        try put(value, for: KVKey(key))
    }

    /// Validates a textual key before performing explicit removal.
    @discardableResult
    public mutating func remove(_ key: String) throws(KVError) -> KVLookup<Value> {
        remove(try KVKey(key))
    }

    private func checkKey(_ key: KVKey) throws(KVError) {
        guard key.utf8.count <= limits.maximumKeyBytes else {
            throw .keyTooLong(maximum: limits.maximumKeyBytes)
        }
    }

    private func checkCapacity() throws(KVError) {
        guard storage.count < limits.maximumEntries else {
            throw .entryLimitExceeded(maximum: limits.maximumEntries)
        }
    }
}

extension KVMap: Sendable where Value: Sendable {}
