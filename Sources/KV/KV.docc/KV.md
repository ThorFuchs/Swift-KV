# ``KV``

Model exact finite key-value mappings with explicit key identity, presence and mutation.

## Overview

KV is a pure Swift model. It has no database, file, JSON codec or global
namespace. Use ``KVKey`` to protect UTF-8 byte identity, ``KVMap`` for a generic
mapping and ``KVLookup`` to distinguish missing from present.

## Topics

### Guides

- <doc:GettingStarted>
- <doc:KeyIdentity>
- <doc:PersistenceBoundary>

### Core types

- ``KVKey``
- ``KVMap``
- ``KVLookup``
- ``KVEntry``
- ``KVLimits``
- ``KVError``
