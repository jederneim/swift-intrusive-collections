// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

// Swift Testing does not support macro expansion tests, so XCTest is used here.
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest

// Macro implementations build for the host, so the corresponding module is not available when cross-compiling. Cross-compiled tests may still make use of the macro itself in end-to-end tests.
#if canImport(ContainerOfMacros)
    import ContainerOfMacros
#endif

final class StoredPropertyMetadataMacroTests: XCTestCase {
    #if canImport(ContainerOfMacros)
        let testMacros: [String: Macro.Type] = [
            "StoredPropertyMetadata": StoredPropertyMetadataMacro.self
        ]
    #endif

    func testMacroExpansion() throws {
        #if canImport(ContainerOfMacros)
            assertMacroExpansion(
                """
                @StoredPropertyMetadata
                struct X {
                    var foo: Int64 {
                        didSet {}
                    }
                    static let aaa = 0
                    let xxx: Int? = 0
                    var bar: [Float32]
                    var yyy: Bool {
                        return true
                    }
                    func zzz() -> String {
                        return ""
                    }
                    var node: Node
                    let bbb = 0.2
                }
                """,
                expandedSource: """
                    struct X {
                        var foo: Int64 {
                            didSet {}
                        }
                        static let aaa = 0
                        let xxx: Int? = 0
                        var bar: [Float32]
                        var yyy: Bool {
                            return true
                        }
                        func zzz() -> String {
                            return ""
                        }
                        var node: Node
                        let bbb = 0.2
                    }

                    extension X : StoredPropertyMetadataProvider {
                        public enum StoredPropertyMetadata: StoredPropertyMetadataProtocol {
                            case foo, xxx, bar, node, bbb
                            @inlinable @inline(always) public var offset: Int {
                                func padding(alignment: Int, at offset: Int) -> Int {
                                    if alignment == 0 || offset.isMultiple(of: alignment) {
                                        return 0
                                    } else {
                                        return alignment - offset % alignment
                                    }
                                }
                                func _typeOf<__macro_local_1TfMu_: ~Copyable>(_: borrowing __macro_local_1TfMu_) -> __macro_local_1TfMu_.Type {
                                    //assertionFailure()
                                    return __macro_local_1TfMu_.self
                                }
                                func _sizeOfMember<__macro_local_6StructfMu_: ~Copyable, __macro_local_6MemberfMu_: ~Copyable>(
                                    of _: __macro_local_6StructfMu_.Type,
                                    _: (borrowing __macro_local_6StructfMu_) -> __macro_local_6MemberfMu_.Type
                                ) -> Int {
                                    MemoryLayout<__macro_local_6MemberfMu_>.size
                                }
                                func _paddingForMember<__macro_local_6StructfMu_: ~Copyable, __macro_local_6MemberfMu_: ~Copyable>(
                                    of _: __macro_local_6StructfMu_.Type,
                                    at offset: Int,
                                    _: (borrowing __macro_local_6StructfMu_) -> __macro_local_6MemberfMu_.Type
                                ) -> Int {
                                    padding(alignment: MemoryLayout<__macro_local_6MemberfMu_>.alignment, at: offset)
                                }
                                switch self {
                                case .foo:
                                    return 0
                                case .xxx:
                                    var offset = 0
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.foo)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.xxx)
                                    }
                                    return offset
                                case .bar:
                                    var offset = 0
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.foo)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.xxx)
                                    }
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.xxx)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.bar)
                                    }
                                    return offset
                                case .node:
                                    var offset = 0
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.foo)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.xxx)
                                    }
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.xxx)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.bar)
                                    }
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.bar)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.node)
                                    }
                                    return offset
                                case .bbb:
                                    var offset = 0
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.foo)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.xxx)
                                    }
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.xxx)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.bar)
                                    }
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.bar)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.node)
                                    }
                                    offset += _sizeOfMember(of: X.self) {
                                        _typeOf($0.node)
                                    }
                                    offset += _paddingForMember(of: X.self, at: offset) {
                                        _typeOf($0.bbb)
                                    }
                                    return offset
                                }
                            }
                        }
                    }
                    """,
                macros: testMacros
            )
        #else
            throw XCTSkip(
                "macros are only supported when running tests for the host platform"
            )
        #endif
    }
}
