# Developer Surface R1 — idiomatic Swift, one KV contract

2026-12-16. Candidate review, not stable API. The normative contract is
[KV-K0](../Specification/KV-K0.md) plus the additive
[Swift authoring profile](../Specification/KV-K0.1-Surface.md).

## Design position

A finite homogeneous associative map does not need an SQL-like language.
SQL has statements, a grammatical AST and distinct execution; KV has exact
keys, associations, lookup and a handful of explicit operations. Preserve a
concrete generic value model, with direct Swift API as the reference surface.
Apply the lessons of grammar-oriented DSL design: semantic model independent
of authoring, no implicit conversion, compile-time roles, one implementation
path, diagnostics, negative compilation and independent executable witnesses.

## Surface

| Element | Primary API | Convenience |
| --- | --- | --- |
| Identity | KVKey(String), KVKey(utf8:) | Both validated and throwing |
| Read | lookup(KVKey), contains(KVKey) | read-only map[key]; textual throwing overloads |
| Create | KVMap<Value>() / KVMap(entries:) | KVEntry(key: String, value:) |
| Write | insert, replace, put, remove | textual throwing overloads |
| Enumeration | keysInUTF8Order, entriesInUTF8Order | ordinary Sequence operations on snapshots |
| Configuration | KVLimits | explicit candidate default |

Prevalidated reusable identifiers avoid repeated key validation. A textual
overload is exactly a single KVKey construction plus delegation. Neither
subscript may assign, including nil. A String read can fail validation; it
must use try. A KVKey read needs no try. Key equality never uses String equality.

No implicit coercion or unvalidated string literal conformance. Generic
KVMap<Value> is homogeneous at its Swift type boundary; KVMap<JSON> could
hold heterogeneous JSON values once a separate adapter is admitted. A typed
setting descriptor with a codec and expected Value type is a future layer
for heterogeneous persistent settings, not a feature of the generic map.

## Result builder experiment

See Experiments/Surface/BuilderWitness.swift. Consumer-side generic builder
creates a finite sequence of already validated KVEntry values and delegates to
the same throwing map initializer. Actual Swift 6.4.2 experiment:

- inferred throwing builder closure rejected: conversion from any Error to
  KVError; typed throws was not inferred for this particular authoring shape;
- explicit closure declaration with throws(KVError) compiled and executed;
- conditional and loop composition produced the same ordered entries as
  reference sequence import; duplicate and capacity failures preserved.

The builder stages arrays of entries before validating map-level capacity.
Do not present it as a bounded streaming initializer. No performance advantage
was measured. It adds inference/diagnostic burden and ceremony for a small
collection. **Disposition: retain experiment; do not export builder in KV.**
Consider nonthrowing authoring drafts or separate builder product only on
concrete demand, with clear validation timing, memory and diagnostics.

## Modern Swift choices

- Typed throws(KVError) at every domain validation boundary.
- Generic value type with conditional Sendable and conditional Equatable
  only where equality has a defined meaning.
- Read-only throwing/nonthrowing accessors distinguish validation from lookup.
- Standard Swift collection functionality on explicit snapshots; the map itself
  does not promise stable Collection indices or intrinsic iteration ordering.
- No unsafe/unchecked Sendable, dynamic member lookup, implicit dictionary
  literals, macros, SwiftSyntax dependency, SwiftUI/ContentBuilder dependency,
  parameter packs or custom operators in the public core. They do not address
  a demonstrated modeling constraint.
- Later adapters may introduce typed codecs, asynchronous store capability
  and transaction scope as distinct contracts. Do not equate synchronous
  in-memory conformance with persistence, observation or concurrency.

K0.1 maintains provisional K0 resource bounds and does not freeze ABI/API.
