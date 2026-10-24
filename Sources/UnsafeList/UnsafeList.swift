// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

/// An intrusive doubly linked (bidirectional) list.
///
/// This is a wrapper around a head node.
/// See `UnsafeListNode` for details.
///
/// This type does not conform to `Sequence` because `Sequence` is incompatible
/// with `~Copyable` types.
/// Given the limited use cases of intrusive linked lists, this should not be a
/// significant issue.
public struct UnsafeList: ~Copyable {
    // Because self-linking is not possible in `init()`, the head starts unlinked.
    private var head: UnsafeListNode

    public init() {
        self.head = .init()
    }

    deinit {
        precondition(isEmpty)
    }

    public var isEmpty: Bool {
        guard head.isLinked else { return true }
        return head.isSelfLinked
    }

    public var pFirst: UnsafeListNode.Pointer? {
        return isEmpty ? nil : head.pNext
    }

    public var pLast: UnsafeListNode.Pointer? {
        return isEmpty ? nil : head.pPrev
    }

    /// Removes all nodes from the list.
    @unsafe public mutating func removeAll() {
        while !isEmpty {
            _ = unsafe popLast()
        }
    }

    /// Appends the node to the end of the list.
    @unsafe public mutating func append(
        _ pNode: UnsafeListNode.Pointer
    ) {
        unsafe head.selfLinkIfNotLinked()
        unsafe UnsafeListNode.insert(pNode, after: head.pPrev!)
    }

    /// Prepends the node to the beginning of the list.
    @unsafe public mutating func prepend(
        _ pNode: UnsafeListNode.Pointer
    ) {
        unsafe head.selfLinkIfNotLinked()
        unsafe UnsafeListNode.insert(pNode, before: head.pNext!)
    }

    /// Removes and returns the last node of the list.
    @unsafe public mutating func popLast(
    ) -> UnsafeListNode.Pointer? {
        guard let pLast else { return nil }
        unsafe UnsafeListNode.remove(pLast)
        return pLast
    }

    /// Removes and returns the first node of the list.
    @unsafe public mutating func popFirst(
    ) -> UnsafeListNode.Pointer? {
        guard let pFirst else { return nil }
        unsafe UnsafeListNode.remove(pFirst)
        return pFirst
    }

    /// Appends the nodes of the given list to the end of this list, leaving the
    /// given list empty.
    @unsafe public mutating func append(
        contentsOf list: inout UnsafeList
    ) {
        guard !list.isEmpty else { return }
        unsafe head.selfLinkIfNotLinked()
        unsafe UnsafeListNode.insertAsList(&list.head, after: head.pPrev!)
    }

    /// Prepends the nodes of the given list to the beginning of this list, leaving
    /// the given list empty.
    @unsafe public mutating func prepend(
        contentsOf list: inout UnsafeList
    ) {
        guard !list.isEmpty else { return }
        unsafe head.selfLinkIfNotLinked()
        unsafe UnsafeListNode.insertAsList(&list.head, before: head.pNext!)
    }

    /// Calls the given closure on each node in the list.
    ///
    /// Please do not remove nodes inside the closure.
    /// If you need to remove some of them during iteration, use a temporary
    /// list instead:
    /// ```
    /// var temp = UnsafeList()
    /// while let pNode = list.popFirst() {
    ///     // ...
    ///     temp.append(pNode)
    /// }
    /// list.append(contentsOf: &temp)
    /// ```
    @unsafe public func forEach<E>(
        _ body: (UnsafeListNode.Pointer) throws(E) -> Void
    ) rethrows {
        guard !isEmpty else { return }

        var pNode = head.pNext!
        let pHead = unsafe pNode.pointee.pPrev!
        while pNode != pHead {
            let pNext = unsafe pNode.pointee.pNext!
            try body(pNode)
            pNode = pNext
        }
    }

    /// Calls the given closure on each node in the list in reverse order.
    ///
    /// See `forEach(_:)` for details.
    @unsafe public func forEachReverse<E>(
        _ body: (UnsafeListNode.Pointer) throws(E) -> Void
    ) rethrows {
        guard !isEmpty else { return }

        var pNode = head.pPrev!
        let pHead = unsafe pNode.pointee.pNext!
        while pNode != pHead {
            let pPrev = unsafe pNode.pointee.pPrev!
            try body(pNode)
            pNode = pPrev
        }
    }
}
