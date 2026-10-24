// swift-tools-version: 6.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "swift-intrusive-collections",
    platforms: [.macOS(.v12), .iOS(.v15), .tvOS(.v15), .watchOS(.v9), .macCatalyst(.v15)],
    products: [
        .library(
            name: "ContainerOf",
            targets: ["ContainerOf"],
        ),
        .library(
            name: "UnsafeList",
            targets: ["UnsafeList"],
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "603.0.0-latest"),
    ],
    targets: [
        .macro(
            name: "ContainerOfMacros",
            dependencies: [
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "ContainerOf",
            dependencies: [
                "ContainerOfMacros",
            ]
        ),
        .testTarget(
            name: "ContainerOfTests",
            dependencies: [
                "ContainerOf",
                "ContainerOfMacros",
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax"),
            ]
        ),

        .target(
            name: "UnsafeList",
        ),
        .testTarget(
            name: "UnsafeListTests",
            dependencies: [
                "UnsafeList",
                "ContainerOf",
            ],
        ),
    ],
    swiftLanguageModes: [.v6]
)
