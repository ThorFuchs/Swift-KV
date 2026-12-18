# Getting started

Construct a map, insert an association and distinguish missing from present.

```swift
import KV

let key = try KVKey("selection")
let missing = try KVKey("missing")
var map = KVMap<Int?>()
try map.insert(nil, for: key)
precondition(map.lookup(key) == .present(nil))
precondition(map.lookup(missing) == .missing)
let previous = try map.put(7, for: key)
precondition(previous == .present(nil))
precondition(map.remove(key) == .present(7))
precondition(map.isEmpty)
```

Use insert for new keys, replace for existing keys, and put for deliberate
upsert. Only remove deletes an association. A duplicate insert is an error,
even if the value is nil. No dictionary literal or mutable subscript is
provided, so there is no implicit winner or optional-as-delete rule.

## Textual and prevalidated keys

The textual shorthand validates the key on every operation. Use a prevalidated
key for repeated lookups. The read-only subscript still returns a presence enum,
and textual reads throw on invalid keys. Writes always use named methods.

```swift
import KV

var settings = try KVMap(entries: [
    KVEntry(key: "selection", value: nil as Int?),
    KVEntry(key: "fontSize", value: 14)
])
let fontSize = try KVKey("fontSize")
precondition(settings[fontSize] == .present(14))
try settings.put(16, for: "fontSize")
let current = try settings["fontSize"]
precondition(current == .present(16))
let selection = try settings["selection"]
precondition(selection == .present(nil))
let absent = try settings.remove("absent")
precondition(absent == .missing)
```

No custom result builder or macro is needed to construct the map. A separate
experimental builder witness is not part of the public KV surface.
