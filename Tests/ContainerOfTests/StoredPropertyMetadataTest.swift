// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

import Testing

@testable import ContainerOf

struct Node {
    var pPrev: UnsafeMutablePointer<Node>?
    var pNext: UnsafeMutablePointer<Node>?
}

@StoredPropertyMetadata
struct XXX {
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

@Test
func offsetTests() async throws {
    #expect(
        // Observed properties are not plain stored properties.
        // They occupy storage but cannot be accessed directly.
        XXX.StoredPropertyMetadata.foo.offset
            == 0 /* MemoryLayout<XXX>.offset(of: \.foo) => nil */
    )
    #expect(
        XXX.StoredPropertyMetadata.xxx.offset
            == MemoryLayout<XXX>.offset(of: \.xxx)
    )
    #expect(
        XXX.StoredPropertyMetadata.bar.offset
            == MemoryLayout<XXX>.offset(of: \.bar)
    )
    #expect(
        XXX.StoredPropertyMetadata.node.offset
            == MemoryLayout<XXX>.offset(of: \.node)
    )
    #expect(
        XXX.StoredPropertyMetadata.bbb.offset
            == MemoryLayout<XXX>.offset(of: \.bbb)
    )
}
