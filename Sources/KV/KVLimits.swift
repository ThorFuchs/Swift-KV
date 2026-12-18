/// Map resource profile. Generic value payload size is not measured by this profile.
public struct KVLimits: Sendable, Equatable {
    /// Maximum number of distinct associations, including nil/null associations.
    public let maximumEntries: Int
    /// Maximum UTF-8 key length, at or below KVKey's construction ceiling.
    public let maximumKeyBytes: Int

    /// Constructs explicit validated bounds. Zero entries admits only an empty map.
    public init(maximumEntries: Int, maximumKeyBytes: Int = KVKey.maximumUTF8Bytes) throws(KVError) {
        guard maximumEntries >= 0, maximumKeyBytes > 0,
              maximumKeyBytes <= KVKey.maximumUTF8Bytes else { throw .invalidLimits }
        self.maximumEntries = maximumEntries
        self.maximumKeyBytes = maximumKeyBytes
    }

    private init(defaultEntries: Int, defaultKeyBytes: Int) {
        maximumEntries = defaultEntries
        maximumKeyBytes = defaultKeyBytes
    }

    /// K0's provisional default: 100,000 associations, keys at most 4,096 bytes.
    public static let `default` = Self(defaultEntries: 100_000, defaultKeyBytes: KVKey.maximumUTF8Bytes)
}
