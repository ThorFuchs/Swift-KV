# K1-R0 — dependency and semantic qualification (2026-12-18)

PASS: actual Swift 6.4.2 Linux dependency resolution to exact Swift-JSON 1.13.0,
peeled commit 7ee839c95df0f92c93d22e9e26e04f82fd29e83f. The four independent
Swift Testing witnesses compiled and executed under strict concurrency and
memory-safety flags with warnings-as-errors. JSON value/writer exactness,
NFC/NFD, duplicate decoded object key and other strict grammar failures,
and finite parser/writer budgets exercised. [Receipt](qualification.json).
The draft [wire contract](../../../Specification/KV-K1-JSON.md) fixes the
initial envelope, exact semantic equality and explicit limits. Actual adapter
work is R1, not part of this receipt. Raw logs retained locally, not committed.
