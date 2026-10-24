// SPDX-License-Identifier: BSL-1.0

// Distributed under the Boost Software License, Version 1.0.
//    (See accompanying file LICENSE_1_0.txt or copy at
//          https://www.boost.org/LICENSE_1_0.txt)

import Foundation
import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct StoredPropertyMetadataMacro: ExtensionMacro {
    public enum SyntaxError: Error, CustomDebugStringConvertible {
        case notAStruct
        case memberWithoutName
        case unexpectedAccessorSpecifier(TokenKind)
        case unsupportedAccessorSpecifier(Keyword)

        public var debugDescription: String {
            switch self {
            case .notAStruct:
                return "Expected a struct"
            case .memberWithoutName:
                return "There's an unnamed member in the struct"
            case .unexpectedAccessorSpecifier(let token):
                return "Unexpected accessor specifier '\(token)' is passed."
            case .unsupportedAccessorSpecifier(let keyword):
                return "Accessor specifier '\(keyword)' is not supported."
            }
        }
    }

    private static func extractStoredProperties(
        from structDecl: StructDeclSyntax
    ) throws -> [IdentifierPatternSyntax] {
        var storedProperties: [IdentifierPatternSyntax] = []
        memberLoop: for member in structDecl.memberBlock.members {
            guard let varDecl = member.decl.as(VariableDeclSyntax.self) else {
                // Not a property; skip it.
                continue memberLoop
            }

            for modifier in varDecl.modifiers {
                guard case .keyword(let modifier) = modifier.name.tokenKind
                else {
                    continue
                }

                switch modifier {
                case .static:
                    // Not an instance member; skip it.
                    continue memberLoop
                default:
                    // Ignore other modifiers.
                    continue
                }
            }

            for binding in varDecl.bindings {
                if let accessorBlock = binding.accessorBlock {
                    switch accessorBlock.accessors {
                    case .accessors(let accessors):
                        for accessor in accessors {
                            guard
                                case .keyword(let specifier) = accessor
                                    .accessorSpecifier.tokenKind
                            else {
                                // Unreachable unless SwiftSyntax has a bug.
                                throw SyntaxError.unexpectedAccessorSpecifier(
                                    accessor.accessorSpecifier.tokenKind
                                )
                            }
                            switch specifier {
                            case .get, .set, .`init`:
                                // A computed property; skip it.
                                continue memberLoop
                            case .didSet, .willSet:
                                // Ignore property observers.
                                continue
                            default:
                                // Undocumented specifiers are not supported.
                                // See `AccessorDeclSyntax.accessorSpecifier`
                                // for the complete list.
                                throw SyntaxError.unsupportedAccessorSpecifier(
                                    specifier
                                )
                            }
                        }
                    case .getter:
                        // A computed property; skip it.
                        continue memberLoop
                    }
                }

                guard
                    let storedProperty = binding.pattern.as(IdentifierPatternSyntax.self)
                else {
                    throw SyntaxError.memberWithoutName
                }
                storedProperties.append(storedProperty)
            }
        }
        return storedProperties
    }

    private static func enumCasePattern(
        name: TokenSyntax
    ) -> SwitchCaseItemSyntax {
        return .init(
            pattern: ExpressionPatternSyntax(
                expression: MemberAccessExprSyntax(
                    declName: .init(baseName: name.trimmed)
                )
            )
        )
    }

    private static func enumCaseLabel(
        _ name: IdentifierPatternSyntax
    ) -> SwitchCaseLabelSyntax {
        return .init {
            enumCasePattern(name: name.identifier)
        }
    }

    // Based on https://github.com/swiftlang/swift/blob/main/docs/ABI/TypeLayout.rst
    // Although this layout algorithm is not strictly guaranteed, it is expected
    // to remain stable for a long time.
    private static let paddingFuncDecl = DeclSyntax(
        """
        func padding(alignment: Int, at offset: Int) -> Int {
            if alignment == 0 || offset.isMultiple(of: alignment) {
                return 0
            } else {
                return alignment - offset % alignment
            }
        }
        """
    )

    // The generated function is never called; it exists only to assist type
    // inference.
    private static func makeTypeOfFuncDecl(
        _ genericT: TokenSyntax
    ) -> DeclSyntax {
        """
        func _typeOf<\(genericT): ~Copyable>(_: borrowing \(genericT)) -> \(genericT).Type {
            //assertionFailure()
            return \(genericT).self
        }
        """
    }

    // The trailing closure should contain only `_typeOf($0.xxx)`, where `xxx` is a property name.
    // The generated function never calls the closure.
    private static func makeSizeOfMemberFuncDecl(
        _ genericStruct: TokenSyntax,
        _ genericMember: TokenSyntax
    ) -> DeclSyntax {
        """
        func _sizeOfMember<\(genericStruct): ~Copyable, \(genericMember): ~Copyable>(
            of _: \(genericStruct).Type,
            _: (borrowing \(genericStruct)) -> \(genericMember).Type
        ) -> Int {
            MemoryLayout<\(genericMember)>.size
        }
        """
    }

    // The trailing closure should contain only `_typeOf($0.xxx)`, where `xxx` is a property name.
    // The generated function never calls the closure.
    private static func makePaddingForMemberFuncDecl(
        _ genericStruct: TokenSyntax,
        _ genericMember: TokenSyntax
    ) -> DeclSyntax {
        """
        func _paddingForMember<\(genericStruct): ~Copyable, \(genericMember): ~Copyable>(
            of _: \(genericStruct).Type,
            at offset: Int,
            _: (borrowing \(genericStruct)) -> \(genericMember).Type
        ) -> Int {
            padding(alignment: MemoryLayout<\(genericMember)>.alignment, at: offset)
        }
        """
    }

    // Calculates offsets from `MemoryLayout<T>.size` and `MemoryLayout<T>.alignment`.
    // The generated code is expected to be optimized away in release builds.
    private static func offsetGetterBody(
        for structDecl: StructDeclSyntax,
        with storedProperties: [IdentifierPatternSyntax],
        in context: some MacroExpansionContext
    ) -> CodeBlockItemListSyntax {
        // Shadowing generic parameters is an error in Swift 6, so use unique names.
        let genericT = context.makeUniqueName("T")
        let genericStruct = context.makeUniqueName("Struct")
        let genericMember = context.makeUniqueName("Member")

        return .init {
            paddingFuncDecl
            makeTypeOfFuncDecl(genericT)
            makeSizeOfMemberFuncDecl(genericStruct, genericMember)
            makePaddingForMemberFuncDecl(genericStruct, genericMember)
            SwitchExprSyntax(
                subject: DeclReferenceExprSyntax(baseName: .keyword(.self))
            ) {
                if let firstStoredProperty = storedProperties.first {
                    SwitchCaseSyntax(
                        label: .case(enumCaseLabel(firstStoredProperty))
                    ) {
                        CodeBlockItemSyntax("return 0")
                    }
                    for i in 1..<storedProperties.count {
                        SwitchCaseSyntax(
                            label: .case(
                                enumCaseLabel(storedProperties[i])
                            )
                        ) {
                            CodeBlockItemSyntax("var offset = 0")
                            for j in 0..<i {
                                CodeBlockItemListSyntax(
                                    """
                                    offset += _sizeOfMember(of: \(raw: structDecl.name.trimmed).self) {
                                        _typeOf($0.\(raw: storedProperties[j].trimmed))
                                    }
                                    offset += _paddingForMember(of: \(raw: structDecl.name.trimmed).self, at: offset) {
                                        _typeOf($0.\(raw: storedProperties[j+1].trimmed))
                                    }
                                    """
                                )
                            }
                            CodeBlockItemSyntax("return offset")
                        }
                    }
                }
            }
        }
    }

    private static func extensionDecl(
        for structDecl: StructDeclSyntax,
        with storedProperties: [IdentifierPatternSyntax],
        in context: some MacroExpansionContext
    ) -> ExtensionDeclSyntax {
        ExtensionDeclSyntax(
            extendedType: IdentifierTypeSyntax(name: structDecl.name),
            inheritanceClause: .init(
                inheritedTypes: [
                    InheritedTypeSyntax(
                        type: IdentifierTypeSyntax(
                            name: "StoredPropertyMetadataProvider"
                        )
                    )
                ]
            )
        ) {
            EnumDeclSyntax(
                modifiers: [.init(name: .keyword(.public))],
                name: "StoredPropertyMetadata",
                inheritanceClause: .init(
                    inheritedTypes: [
                        InheritedTypeSyntax(
                            type: IdentifierTypeSyntax(
                                name: "StoredPropertyMetadataProtocol"
                            )
                        )
                    ]
                )
            ) {
                if !storedProperties.isEmpty {
                    EnumCaseDeclSyntax {
                        storedProperties.map {
                            EnumCaseElementSyntax(name: $0.identifier)
                        }
                    }
                }
                VariableDeclSyntax(
                    attributes: [
                        .attribute("@inlinable"), .attribute("@inline(always)"),
                    ],
                    modifiers: [.init(name: .keyword(.public))],
                    bindingSpecifier: .keyword(.var)
                ) {
                    PatternBindingSyntax(
                        pattern: IdentifierPatternSyntax(identifier: "offset"),
                        typeAnnotation: .init(
                            type: IdentifierTypeSyntax(name: "Int")
                        ),
                        accessorBlock: .init(
                            accessors: .getter(
                                offsetGetterBody(
                                    for: structDecl,
                                    with: storedProperties,
                                    in: context
                                )
                            )
                        )
                    )
                }
            }
        }
    }

    public static func expansion(
        of node: SwiftSyntax.AttributeSyntax,
        attachedTo declaration: some SwiftSyntax.DeclGroupSyntax,
        providingExtensionsOf type: some SwiftSyntax.TypeSyntaxProtocol,
        conformingTo protocols: [SwiftSyntax.TypeSyntax],
        in context: some SwiftSyntaxMacros.MacroExpansionContext
    ) throws -> [SwiftSyntax.ExtensionDeclSyntax] {
        guard let structDecl = declaration.as(StructDeclSyntax.self) else {
            throw SyntaxError.notAStruct
        }
        let storedProperties = try extractStoredProperties(from: structDecl)
        return [extensionDecl(for: structDecl, with: storedProperties, in: context)]
    }
}

@main
struct StoredPropertyMetadataMacrosPlugin: CompilerPlugin {
    let providingMacros: [any Macro.Type] = [
        StoredPropertyMetadataMacro.self
    ]
}
