// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

/// A node of an intrusive doubly linked (bidirectional) list.
///
/// Note that this is an **intrusive** linked list, not a regular one.
///
/// This is not a container; it does not provide storage for user data.
/// Instead, you embed a node directly in your type (hence the term
/// "intrusive").
/// The API is agnostic to the user type, so you need to recover a reference to
/// the containing instance using pointer arithmetic.
/// This can be complicated in Swift; the simplest approach is to place the node
/// as the first stored property of your type (see the `ContainerOf` module for
/// a more general approach).
///
/// - Warning: Because intrusive linked lists rely on user-supplied storage
///   and escaping pointers, which Swift does not officially support, they are
///   inherently unsafe. Users must manually manage object lifetimes and
///   correctly associate nodes with their corresponding user types. Failure to
///   do so can result in memory corruption or type confusion. This
///   implementation is intended for low-level systems programming rather than
///   general application development.
///
/// - Warning: Implementing this pattern in Swift poses particular challenges
///   with respect to memory address stability. Pointers obtained during
///   `init()` may be unreliable because initialized values can be relocated,
///   and consuming an instance may also move it in memory. Although escaping
///   pointers can be used in practice with extreme caution, their fundamental
///   risks in Swift remain.
///
/// This technique is widely used in kernels and embedded systems.
/// Lists themselves need not allocate any storage, at the expense of safety;
/// this trade-off can be necessary when memory constraints are severe.
/// For comparison, the Rust implementation in the Linux kernel adds notable
/// safety measures:
/// https://rust.docs.kernel.org/kernel/list/struct.List.html
///
/// ```
///              bidirectional linked list
///
///            node         node         node
///         +--------+   +--------+   +--------+
///   ...-->|  next--+-->|  next--+-->|  next--+-->...
///   ...<--+--prev  |<--+--prev  |<--+--prev  |<--...
///         +--------+   +--------+   +--------+
///
///
///                intrusive linked list
///
///         container                 container
///         +--------+                +--------+
///         |        |                |        |
///      +--+-[node]-+-----[head]-----+-[node]-+--+
///      |  |        |                |        |  |
///      |  +--------+                +--------+  |
///      |    (last)                    (first)   |
///      +----------------- ... ------------------+
/// ```
///
/// When linked, a node is part of a circular list.
/// Each list has an anchor node called the "head".
/// The head of an empty list is self-linked.
/// Unless otherwise noted, the methods are intended for regular (non-head)
/// nodes.
///
/// The list does not track node membership, so you can insert or remove nodes
/// without direct access to the list itself.
///
/// You must remove nodes from their list before they are deinitialized.
/// Automatic removal is not performed because it cannot be done safely.
@unsafe public struct UnsafeListNode: ~Copyable {
    public typealias Pointer = UnsafeMutablePointer<Self>

    // A partially linked node (with only one of the links set) is invalid.
    public private(set) var pPrev: Pointer?
    public private(set) var pNext: Pointer?

    public var isLinked: Bool {
        assert((pPrev == nil) == (pNext == nil))
        return pPrev != nil
    }

    public init() {
        self.pPrev = nil
        self.pNext = nil
    }

    // Automatic removal is not performed because it cannot be done safely.
    deinit {
        precondition(!isLinked || isSelfLinked, "remove before deinit")
    }

    /// Links two nodes to each other.
    ///
    /// Always use this method when updating links so that the opposite link is
    /// never left un-updated.
    ///
    /// ```
    /// ... [Behind] <=> [Ahead] ...
    ///            ^^^^^^^
    /// ```
    ///
    /// `pBehind` and `pAhead` must point to valid instances.
    /// The caller must ensure that `pBehind.pointee.pNext` and
    /// `pAhead.pointee.pPrev` can safely be overwritten.
    /// This method does not (and cannot) verify this.
    @unsafe private static func doLinkEachOther(
        _ pBehind: Pointer,
        _ pAhead: Pointer
    ) {
        unsafe pBehind.pointee.pNext = pAhead
        unsafe pAhead.pointee.pPrev = pBehind
    }

    /// Resets the links.
    ///
    /// This method does not remove the node from its list; it simply clears
    /// the links.
    ///
    /// `pNode` must point to a valid instance.
    /// The caller must ensure that `pNode.pointee.pPrev` and
    /// `pNode.pointee.pNext` can safely be overwritten.
    /// This method does not (and cannot) verify this.
    ///
    /// Do not reset a node with `self = .init()`.
    /// Doing so invokes `deinit`, which causes an invariant violation if the
    /// node is linked.
    @unsafe private static func doReset(
        _ pNode: Pointer
    ) {
        unsafe pNode.pointee.pPrev = nil
        unsafe pNode.pointee.pNext = nil
    }

    /// Returns whether the nodes are adjacent.
    ///
    /// This method checks whether `pBehind` is the immediate predecessor of
    /// `pAhead`, and vice versa.
    /// It is intended for use in assertions.
    private static func areAdjacent(
        _ pBehind: Pointer,
        _ pAhead: Pointer
    ) -> Bool {
        return pBehind.pointee.isLinked
            && pAhead.pointee.isLinked
            && pBehind.pointee.pNext! == pAhead
            && pAhead.pointee.pPrev! == pBehind
    }

    /// Inserts the node between two adjacent nodes.
    ///
    /// Precondition:
    /// ```
    /// nil <== [Node] ==> nil
    ///
    /// ... <=> [NewPrev] <=> [NewNext] <=> ...
    ///                 ^^^^^^^
    /// ```
    ///
    /// Result:
    /// ```
    /// ... <=> [NewPrev] <=> [Node] <=> [NewNext] <=> ...
    ///                 ^^^^^^^    ^^^^^^^
    /// ```
    ///
    /// `pNode` must not be linked.
    /// `pNewPrev` and `pNewNext` must be adjacent.
    @unsafe private static func doInsert(
        _ pNode: Pointer,
        after pNewPrev: Pointer,
        before pNewNext: Pointer
    ) {
        assert(!pNode.pointee.isLinked)
        assert(Self.areAdjacent(pNewPrev, pNewNext))

        unsafe doLinkEachOther(pNewPrev, pNode)  // undefined behavior
        unsafe doLinkEachOther(pNode, pNewNext)  // undefined behavior
    }

    /// Inserts the node after another node.
    ///
    /// `pNode` must not be linked.
    /// `pNewPrev` must be linked.
    @unsafe public static func insert(
        _ pNode: Pointer,
        after pNewPrev: Pointer
    ) {
        precondition(!pNode.pointee.isLinked)
        precondition(pNewPrev.pointee.isLinked)
        unsafe doInsert(pNode, after: pNewPrev, before: pNewPrev.pointee.pNext!)
    }

    /// Inserts the node before another node.
    ///
    /// `pNode` must not be linked.
    /// `pNewNext` must be linked.
    @unsafe public static func insert(
        _ pNode: Pointer,
        before pNewNext: Pointer
    ) {
        precondition(!pNode.pointee.isLinked)
        precondition(pNewNext.pointee.isLinked)
        unsafe doInsert(pNode, after: pNewNext.pointee.pPrev!, before: pNewNext)
    }

    /// Removes the node from its list.
    ///
    /// If the node is not linked, this method does nothing.
    @unsafe public static func remove(
        _ pNode: Pointer
    ) {
        guard pNode.pointee.isLinked else { return }
        assert(Self.areAdjacent(pNode.pointee.pPrev!, pNode))
        assert(Self.areAdjacent(pNode, pNode.pointee.pNext!))

        unsafe doLinkEachOther(pNode.pointee.pPrev!, pNode.pointee.pNext!)
        unsafe doReset(pNode)
    }
}

// Methods for list heads.
extension UnsafeListNode {
    /// Self-links the head unconditionally.
    @unsafe private mutating func doResetHead() {
        let pSelf = withUnsafeMutablePointer(to: &self) { $0 }  // undefined behavior
        self.pPrev = pSelf
        self.pNext = pSelf
    }

    /// Self-links the head if it is not linked.
    @unsafe mutating func selfLinkIfNotLinked() {
        guard !isLinked else { return }
        unsafe doResetHead()
    }

    var isSelfLinked: Bool {
        assert(isLinked)
        let pNext = pNext!
        let pSelf = pNext.pointee.pPrev!  // Avoids a `mutating get`.
        return pNext == pSelf
    }

    /// Moves the nodes following `pHead` between two adjacent nodes.
    ///
    /// If `pHead` is self-linked (that is, the list is empty), this method does
    /// nothing.
    ///
    /// Precondition:
    /// ```
    /// ... <=> [Last] <=> [Head] <=> [First] <=> ...
    ///              ^^^^^^^    ^^^^^^^
    ///
    /// ... <=> [NewPrev] <=> [NewNext] <=> ...
    ///                 ^^^^^^^
    /// ```
    ///
    /// Result:
    /// ```
    /// => [Head] <=
    ///
    /// ... <=> [NewPrev] <=> [First] <=> ... <=> [Last] <=> [NewNext] <=> ...
    ///                 ^^^^^^^                        ^^^^^^^
    /// ```
    @unsafe private static func doInsertAsList(
        _ pHead: Pointer,
        after pNewPrev: Pointer,
        before pNewNext: Pointer
    ) {
        assert(pHead.pointee.isLinked)
        assert(Self.areAdjacent(pNewPrev, pNewNext))
        guard !pHead.pointee.isSelfLinked else { return }

        unsafe doLinkEachOther(pNewPrev, pHead.pointee.pNext!)
        unsafe doLinkEachOther(pHead.pointee.pPrev!, pNewNext)

        unsafe pHead.pointee.doResetHead()
    }

    /// Moves the nodes following `pHead` to just after `pNewPrev`.
    @unsafe static func insertAsList(
        _ pHead: Pointer,
        after pNewPrev: Pointer
    ) {
        precondition(pHead.pointee.isLinked)
        precondition(pNewPrev.pointee.isLinked)
        unsafe doInsertAsList(
            pHead,
            after: pNewPrev,
            before: pNewPrev.pointee.pNext!
        )
    }

    /// Moves the nodes following `pHead` to just before `pNewNext`.
    @unsafe static func insertAsList(
        _ pHead: Pointer,
        before pNewNext: Pointer
    ) {
        precondition(pHead.pointee.isLinked)
        precondition(pNewNext.pointee.isLinked)
        unsafe doInsertAsList(
            pHead,
            after: pNewNext.pointee.pPrev!,
            before: pNewNext
        )
    }
}
