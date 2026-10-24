// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

import Testing
import ContainerOf

@testable import UnsafeList

@StoredPropertyMetadata
struct X: ~Copyable {
    var node: UnsafeListNode
    var value: Int

    init(_ value: Int) {
        self.node = .init()
        self.value = value
    }

    var address: UnsafeMutablePointer<X> {
        mutating get {
            withUnsafeMutablePointer(to: &self) { $0 }
        }
    }

    mutating func getAddress() -> UnsafeMutablePointer<X> {
        withUnsafeMutablePointer(to: &self) { $0 }
    }
}

private func getAddress(of x: inout X) -> UnsafeMutablePointer<X> {
    withUnsafeMutablePointer(to: &x) { $0 }
}

/// Allocates 10 `X` instances on the heap, with values `0..<10`, and
/// exposes them through a pointer to the first element for the duration of
/// `body`. The nodes must be unlinked from any list by the time `body`
/// returns, since `X`'s `deinit` requires it.
private func withXs<Result: ~Copyable>(
    _ body: (UnsafeMutablePointer<X>) -> Result
) -> Result {
    let pXs = UnsafeMutablePointer<X>.allocate(capacity: 10)
    for i in 0..<10 {
        (pXs + i).initialize(to: X(i))
    }
    defer {
        pXs.deinitialize(count: 10)
        pXs.deallocate()
    }
    return body(pXs)
}

@Test func addressStabilityTests() async throws {
    var x = X(0)
    let pX1 = withUnsafeMutablePointer(to: &x) { $0 }
    let pX2 = getAddress(of: &x)
    let pX3 = x.address
    let pX4 = x.getAddress()
    #expect(pX1 == pX2)
    #expect(pX2 == pX3)
    #expect(pX3 == pX4)
}

// Because self-linking is not possible in `init()`, a list is
// "uninitialized" immediately after `init()`.
// `.isEmpty` must handle this case.
@Test func uninitializedListTests() async throws {
    let list = UnsafeList()
    let isEmpty = list.isEmpty
    #expect(isEmpty)  // `UnsafeList` is not `Copyable`
}

// Simply comparing `.pPrev` and `.pNext` is not enough to determine whether
// the list is empty, because they are equal both in a self-linked list and in
// a single-element list.
// `.isEmpty` must handle this case.
@Test func singleElementListTests() async throws {
    var x = X(0)
    var list = UnsafeList()
    list.append(&x.node)
    let isEmpty = list.isEmpty
    #expect(!isEmpty)  // `UnsafeList` is not `Copyable`
    list.removeAll()
}

@Test func forwardAccessTests() async throws {
    withXs { pXs in
        var list = UnsafeList()
        for i in 0..<10 {
            list.append(&(pXs + i).pointee.node)
        }

        var temp = UnsafeList()
        while let pNode = list.popFirst() {
            temp.append(pNode)
        }

        let listIsEmpty = list.isEmpty
        #expect(listIsEmpty)  // `UnsafeList` is not `Copyable`

        var i = 0
        temp.forEach { pNode in
            let pX = container(of: pNode, in: X.self, as: .node)
            #expect(pX.pointee.value == i)
            i += 1
        }
        #expect(i == 10)
        list.append(contentsOf: &temp)

        let tempIsEmpty = temp.isEmpty
        #expect(tempIsEmpty)  // `UnsafeList` is not `Copyable`

        i = 0
        list.forEach { pNode in
            let pX = container(of: pNode, in: X.self, as: .node)
            #expect(pX.pointee.value == i)
            i += 1
        }
        #expect(i == 10)

        list.removeAll()
    }
}

@Test func backwardAccessTests() async throws {
    withXs { pXs in
        var list = UnsafeList()
        for i in 0..<10 {
            list.prepend(&(pXs + i).pointee.node)
        }

        var temp = UnsafeList()
        while let pNode = list.popLast() {
            temp.prepend(pNode)
        }

        let listIsEmpty = list.isEmpty
        #expect(listIsEmpty)  // `UnsafeList` is not `Copyable`

        var i = 0
        temp.forEachReverse { pNode in
            let pX = container(of: pNode, in: X.self, as: .node)
            #expect(pX.pointee.value == i)
            i += 1
        }
        #expect(i == 10)
        list.prepend(contentsOf: &temp)

        let tempIsEmpty = temp.isEmpty
        #expect(tempIsEmpty)  // `UnsafeList` is not `Copyable`

        i = 0
        list.forEachReverse { pNode in
            let pX = container(of: pNode, in: X.self, as: .node)
            #expect(pX.pointee.value == i)
            i += 1
        }
        #expect(i == 10)

        list.removeAll()
    }
}

@Test func bidirectionalAccessTests() async throws {
    withXs { pXs in
        var list = UnsafeList()
        for i in 0..<10 {
            list.append(&(pXs + i).pointee.node)
        }

        var i = 10
        list.forEachReverse { pNode in
            let pX = container(of: pNode, in: X.self, as: .node)
            #expect(pX.pointee.value == i - 1)
            i -= 1
        }
        #expect(i == 0)

        list.removeAll()
    }
}
