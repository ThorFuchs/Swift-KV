# Key identity and deterministic enumeration

Treat exact encoded UTF-8 as key identity, not Swift String equality.

```swift
import KV

let composed = try KVKey("é")
let decomposed = try KVKey("e\u{301}")
precondition(composed != decomposed)
var map = KVMap<Int>()
try map.insert(1, for: composed)
try map.insert(2, for: decomposed)
precondition(map.count == 2)
precondition(map.keysInUTF8Order() == [decomposed, composed])
```

Keys are nonempty valid UTF-8, excluding NUL, with no case folding or
normalization. A slash or leading zero is data, not a path or number.
The byte initializer rejects malformed sequences. Hash iteration and process
hash values are not serialization conventions. Use explicit sorted snapshots.

The K0 key ceiling is 4,096 UTF-8 bytes; the default map limit is 100,000
associations. Smaller key limits and custom nonnegative entry limits are
supported by KVLimits. These are provisional resource defaults.
