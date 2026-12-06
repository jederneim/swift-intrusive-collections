# swift-intrusive-collections

Low-level building blocks for intrusive data structures in Swift.

> [!WARNING]
> Everything in this package is **unsafe** by design.
> It relies on escaping pointers and pointer arithmetic, and it cannot verify
> types or object lifetimes for you.
> It is intended for low-level systems programming, such as kernels and
> embedded systems, where avoiding allocations matters more than safety.
> Please do not use it in regular applications.

## Overview

In an intrusive data structure, the links are embedded directly in the
elements instead of being allocated by the container.
The data structure therefore needs no storage of its own; in exchange, you are
responsible for managing the elements' memory and lifetimes.

This package provides two libraries:

| Library | Description |
| --- | --- |
| `ContainerOf` | `container(of:in:as:)`, which recovers a pointer to an instance from a pointer to one of its stored properties, like Linux's [`container_of()`][container_of] and Windows' [`CONTAINING_RECORD()`][CONTAINING_RECORD]. Works with `~Copyable` types and does not depend on `KeyPath`. |
| `UnsafeList` | `UnsafeList` and `UnsafeListNode`, an intrusive, circular, doubly linked list. |

## Usage

### ContainerOf

Attach the `@StoredPropertyMetadata` macro to a struct.
The macro generates a `StoredPropertyMetadata` enum with a case for each stored
property, which you then pass to `container(of:in:as:)`.

```swift
import ContainerOf

@StoredPropertyMetadata
struct Item: ~Copyable {
    var foo: Int
    var bar: Double
}

// Given `pBar`, a pointer to the `bar` property of an `Item` instance:
let pItem = container(of: pBar, in: Item.self, as: .bar)
```

Both `UnsafePointer` and `UnsafeMutablePointer` are supported.

### UnsafeList

Embed an `UnsafeListNode` in your type, insert nodes into an `UnsafeList`, and
use `container(of:in:as:)` to get back to your type from each node.

```swift
import ContainerOf
import UnsafeList

@StoredPropertyMetadata
struct Item: ~Copyable {
    var node: UnsafeListNode
    var value: Int
}

// `pItems` points to items whose addresses remain stable while they are
// linked, for example in manually allocated memory.
var list = UnsafeList()
for i in 0..<count {
    list.append(&(pItems + i).pointee.node)
}

list.forEach { pNode in
    let pItem = container(of: pNode, in: Item.self, as: .node)
    print(pItem.pointee.value)
}

// Nodes and lists must be empty before they are deinitialized.
list.removeAll()
```

`UnsafeList` also provides `prepend(_:)`, `popFirst()`, `popLast()`,
`append(contentsOf:)`, `prepend(contentsOf:)`, and `forEachReverse(_:)`.
Because the list does not track node membership, you can also insert or remove
nodes directly with `UnsafeListNode.insert(_:after:)`,
`UnsafeListNode.insert(_:before:)`, and `UnsafeListNode.remove(_:)`.

## Caveats

- **Address stability:** A linked node must not move in memory.
  Swift may relocate values, for example during initialization or when they are
  consumed, so keep linked instances at a stable address, such as in manually
  allocated memory.
- **Removal before deinitialization:** Nodes must be removed from their list
  before they are deinitialized, and a list must be empty before it is
  deinitialized.
  Violations are detected by preconditions; automatic removal is not performed
  because it cannot be done safely.
- **Offset accuracy:** `@StoredPropertyMetadata` computes property offsets from
  the size and alignment of each property, following Swift's
  [type layout rules][TypeLayout].
  The result is usually accurate, but it is not guaranteed.
  Please verify it for your types.
  The macro also cannot detect other macros that change the struct's stored
  properties, so do not combine it with such macros.
- **No `Sequence` conformance:** `UnsafeList` is `~Copyable`, so it cannot
  conform to `Sequence`. Use `forEach(_:)` and `forEachReverse(_:)` instead.

See the documentation comments in the source code for details.

## License

Distributed under the [Boost Software License, Version 1.0](LICENSE_1_0.txt).

[container_of]: https://www.kernel.org/doc/html/latest/driver-api/basics.html#c.container_of
[CONTAINING_RECORD]: https://learn.microsoft.com/en-us/windows/win32/api/ntdef/nf-ntdef-containing_record
[TypeLayout]: https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeLayout.rst
