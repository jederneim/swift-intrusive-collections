// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

import Testing

@testable import ContainerOf

@Test func pointerTests() async throws {
    var xxx = XXX(foo: 1, bar: [2, 3], node: .init())
    let pXXX = withUnsafeMutablePointer(to: &xxx) { $0 }
    withUnsafeMutablePointer(to: &xxx.node) { pNode in
        let pXXX_ = container(of: pNode, in: XXX.self, as: .node)
        #expect(pXXX_ == pXXX)
        #expect(pXXX_.pointee.foo == 1)
    }
}
