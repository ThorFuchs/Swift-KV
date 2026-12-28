import KV

// The accent color was set to "none" on purpose.
var settings = KVMap<String?>()
try settings.insert("dark", for: "theme")
try settings.insert(nil, for: "accent")

for name in ["theme", "accent", "language"] {
    switch try settings[name] {
    case .present(let value?): print("\(name): \(value)")
    case .present(nil): print("\(name): set to nil")
    case .missing: print("\(name): missing")
    }
}

// insert is for new keys, replace for existing ones.
do {
    try settings.insert("light", for: "theme")
} catch {
    print("insert: \(error)")
}
do {
    try settings.replace("en", for: "language")
} catch {
    print("replace: \(error)")
}

// put does both and returns what was there before.
print("put: \(try settings.put("blue", for: "accent"))")
print("remove: \(try settings.remove("language"))")
