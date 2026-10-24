// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

/// Automatically provides a conformance to `StoredPropertyMetadataProvider`.
///
/// The attached type must:
/// - be a struct, and
/// - not have any other attached macros that add, remove, or otherwise alter
///   its stored properties (that is, change its physical layout).
///
/// Because macros are expanded independently, this macro cannot detect
/// whether other macros change the physical layout.
@attached(
    extension,
    names: named(StoredPropertyMetadata),
    conformances: StoredPropertyMetadataProvider
)
public macro StoredPropertyMetadata() =
    #externalMacro(
        module: "ContainerOfMacros",
        type: "StoredPropertyMetadataMacro"
    )

/// A type that defines the associated type `StoredPropertyMetadata`.
///
/// `StoredPropertyMetadata` is generated as an enum by the
/// `@StoredPropertyMetadata` macro, with a case for each stored property of the
/// conforming type.
///
/// Please do not conform to this protocol manually; it is intended to be used
/// only as a generic constraint.
public protocol StoredPropertyMetadataProvider: ~Copyable, ~Escapable {
    associatedtype StoredPropertyMetadata: StoredPropertyMetadataProtocol
}

/// Provides metadata about a stored property that Swift itself does not expose.
///
/// Please do not conform to this protocol manually; it is intended to be used
/// only as a generic constraint.
public protocol StoredPropertyMetadataProtocol {
    /// The offset of the stored property within the struct.
    ///
    /// This property is necessary because:
    /// - `MemoryLayout<T>.offset(of:)` depends on `KeyPath`, and
    /// - `KeyPath` does not support `~Copyable` types and is not available in
    ///   Embedded Swift.
    ///
    /// Once https://github.com/swiftlang/swift/issues/86137 is resolved,
    /// `KeyPath` may become available in Embedded Swift; however, the lack of
    /// `~Copyable` support remains a separate problem.
    ///
    /// The value is intended to match `MemoryLayout<T>.offset(of:)`.
    /// Although it is usually accurate in practice, its accuracy
    /// **is not guaranteed**.
    /// Please verify that it works for your type before use.
    /// See `StoredPropertyMetadataMacro` for details on its limitations.
    ///
    /// You can obtain the actual offset with pointer arithmetic.
    /// Note that `withUnsafeBytes(of:_:)` copies the value, so always use the
    /// mutable variants for pointer arithmetic.
    /// ```
    /// struct X: ~Copyable {
    ///     var foo: Int
    ///     var bar: Float
    /// }
    ///
    /// var x = X(foo: 0, bar: 0)
    /// let pX = withUnsafeMutableBytes(of: &x) { $0 } // UB
    /// let pBar = withUnsafeMutableBytes(of: &x.bar) { $0 } // UB
    /// let offset = pBar.baseAddress! - pX.baseAddress!
    /// ```
    var offset: Int { get }
}
