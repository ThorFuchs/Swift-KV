import KV

let limits = try KVLimits(maximumEntries: 2, maximumKeyBytes: 16)

func load(_ rows: [(String, Int)]) {
    do {
        let entries = try rows.map { key, value in
            try KVEntry(key: key, value: value)
        }
        let map = try KVMap(entries: entries, limits: limits)
        print("loaded \(map.count) entries")
    } catch {
        print("refused: \(error)")
    }
}

load([("width", 640), ("height", 480)])
load([("width", 640), ("width", 800)])
load([("width", 640), ("height", 480), ("depth", 24)])
load([("a-very-long-secret-key", 1)])
load([("", 1)])
