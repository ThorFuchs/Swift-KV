# Workloads

`Experiments/Workloads` measures `KVMap<Int>` at its default limit of 100,000 entries,
next to a plain `[String: Int]`. Every measured step also checks its result. The keys
come from a fixed seed in three shapes: 19 ASCII bytes, 37 bytes with multi-byte
characters, and 256 bytes that differ only at the end.

```sh
python3 -B Tools/K3/workloads.py --output workloads.json
```

These are measurements on two machines, not a performance promise. Up to the section on macOS,
the machine is a shared
4-core Linux x86_64 virtual machine (Intel Xeon 2.10 GHz, Swift 6.4.2, release build).
Medians of five rounds; code that didn't change differed by up to about a factor of two
between two runs, so only larger or consistent differences mean something. All rounds are in
[Evidence/K3](../Evidence/K3).

## What changed

The first run showed two avoidable costs, both fixed without a change to the API:

- `KVKey` fed its bytes to the hasher one at a time. It now combines eight at a time.
- `replace` and `put` looked an existing key up twice. They now write to the entry they found.

Microseconds per operation, before → after:

| | 19 bytes | 37 bytes | 256 bytes |
| --- | --- | --- | --- |
| hash key | 0.09 → 0.05 | 0.15 → 0.04 | 1.30 → 0.16 |
| lookup, present | 0.40 → 0.29 | 0.58 → 0.38 | 2.15 → 1.27 |
| lookup, missing | 0.26 → 0.18 | 0.43 → 0.31 | 1.90 → 0.90 |
| lookup by String | 1.14 → 0.66 | 1.61 → 1.38 | 3.72 → 2.60 |
| replace | 0.77 → 0.20 | 1.45 → 0.29 | 2.90 → 1.02 |
| put, present | 0.98 → 0.31 | 1.29 → 0.34 | 2.98 → 1.11 |
| remove and insert | 1.18 → 0.82 | 1.93 → 0.97 | 5.58 → 2.40 |
| import | 1.23 → 1.26 | 1.70 → 1.07 | 9.38 → 3.10 |
| sorted keys | 0.93 → 0.95 | 1.80 → 1.44 | 6.78 → 7.37 |
| sorted entries | 2.22 → 2.43 | 2.88 → 3.10 | 9.22 → 12.41 |

Hashing takes between about half and an eighth of the time, `replace` and `put` of an existing
key between about a fifth and two fifths. Sorting wasn't changed.

## Next to a dictionary

Microseconds per operation, `KVMap` / `[String: Int]`:

| | 19 bytes | 37 bytes | 256 bytes |
| --- | --- | --- | --- |
| lookup, present | 0.29 / 0.17 | 0.38 / 0.72 | 1.27 / 0.72 |
| import | 1.26 / 1.10 | 1.07 / 1.84 | 3.10 / 2.35 |
| sorted entries | 2.43 / 1.63 | 3.10 / 3.33 | 12.41 / 22.95 |

A `String` dictionary treats `é` and `e` + U+0301 as the same key, so it is a reference for cost, not a replacement.

## Memory

Peak memory that a process of its own adds for 100,000 entries:

| | 19 bytes | 37 bytes | 256 bytes |
| --- | --- | --- | --- |
| `KVMap<Int>` | 5.7 MiB | 7.2 MiB | 28.3 MiB |
| `KVMap<Int>` and its sorted entries | 8.2 MiB | 9.8 MiB | 31.0 MiB |
| `[String: Int]` | 10.3 MiB | 13.3 MiB | 32.9 MiB |

## On macOS

The same program on a hosted Mac (virtual Apple M1, macOS 27.0.1, Swift 6.4.2). The old sources weren't
measured there, so these numbers say nothing about the change above. Compare within a table, not with
the Linux machine.

Microseconds per operation, `KVMap` / `[String: Int]`:

| | 19 bytes | 37 bytes | 256 bytes |
| --- | --- | --- | --- |
| lookup, present | 0.63 / 0.21 | 0.56 / 0.54 | 0.96 / 0.64 |
| import | 1.12 / 0.54 | 1.50 / 1.86 | 4.58 / 2.40 |
| sorted entries | 3.84 / 1.93 | 4.27 / 3.40 | 11.26 / 29.37 |

Microseconds per operation, `KVMap` alone:

| | 19 bytes | 37 bytes | 256 bytes |
| --- | --- | --- | --- |
| hash key | 0.05 | 0.05 | 0.29 |
| lookup, missing | 0.29 | 0.32 | 0.84 |
| lookup by String | 1.05 | 1.31 | 2.86 |
| replace | 0.59 | 0.69 | 0.94 |
| put, present | 0.59 | 0.67 | 1.19 |
| remove and insert | 1.18 | 1.28 | 3.00 |
| sorted keys | 1.08 | 1.80 | 9.15 |

Peak memory for 100,000 entries:

| | 19 bytes | 37 bytes | 256 bytes |
| --- | --- | --- | --- |
| `KVMap<Int>` | 14.5 MiB | 16.1 MiB | 39.1 MiB |
| `KVMap<Int>` and its sorted entries | 16.5 MiB | 18.1 MiB | 41.2 MiB |
| `[String: Int]` | 18.4 MiB | 21.6 MiB | 43.1 MiB |

## Limits

- Changing a copy of a map copies its table once: about 3 to 6 ms for 100,000 entries. Later
  changes to that copy don't.
- `entriesInUTF8Order()` sorts on every call: 0.2 to 1.2 s for 100,000 entries. Keep the
  result instead of calling it in a loop.
- A key over the length limit is refused without reading or copying it: 0.07 to 0.15 µs for 1 MiB.
- Looking up a `String` validates and copies it each time. Code that reads the same key often
  should keep the `KVKey`.
