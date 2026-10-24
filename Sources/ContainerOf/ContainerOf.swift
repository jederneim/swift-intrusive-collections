// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

/// Returns a pointer to the instance that contains the given stored property.
///
/// The usage is the same as that of Linux's `container_of()` and Windows'
/// `CONTAINING_RECORD()` macros.
///
/// - Warning: Although this technique is widely used in kernels and embedded
///   systems, it is unsafe and should be avoided whenever possible.
///   Because no runtime type information is available, there is no way to
///   verify that the returned pointer actually points to an instance of the
///   container type (type confusion).
///   This function blindly trusts the provided type information, so ensuring
///   correctness is the caller's responsibility.
///   Please do not use this function in regular applications.
///
/// `Container` must conform to `StoredPropertyMetadataProvider`.
/// Use the `@StoredPropertyMetadata` macro to provide the conformance instead
/// of implementing it manually.
/// See the `@StoredPropertyMetadata` macro for details.
///
/// `pProperty` must point to the stored property corresponding to
/// `propertyMetadata` in a valid instance of `Container`.
///
/// Example:
/// ```
/// @StoredPropertyMetadata
/// struct X: ~Copyable {
///     var foo: Foo
///     var bar: Bar
/// }
///
/// // ...
///
/// let pX = container(of: pBar, in: X.self, as: .bar)
/// ```
@unsafe @inlinable @inline(always)
public func container<Container, Property>(
    of pProperty: UnsafePointer<Property>,
    in _: Container.Type,
    as propertyMetadata: Container.StoredPropertyMetadata
) -> UnsafePointer<Container>
where
    Container: ~Copyable,
    Container: StoredPropertyMetadataProvider,
    Property: ~Copyable
{
    unsafe UnsafeRawPointer(pProperty)
        .advanced(by: -propertyMetadata.offset)
        .assumingMemoryBound(to: Container.self)
}

/// Returns a mutable pointer to the instance that contains the given stored
/// property.
///
/// This is the mutable variant of `container(of:in:as:)`.
/// See the immutable variant for details.
@unsafe @inlinable @inline(always)
public func container<Container, Property>(
    of pProperty: UnsafeMutablePointer<Property>,
    in _: Container.Type,
    as propertyMetadata: Container.StoredPropertyMetadata
) -> UnsafeMutablePointer<Container>
where
    Container: ~Copyable,
    Container: StoredPropertyMetadataProvider,
    Property: ~Copyable
{
    unsafe UnsafeMutableRawPointer(pProperty)
        .advanced(by: -propertyMetadata.offset)
        .assumingMemoryBound(to: Container.self)
}
