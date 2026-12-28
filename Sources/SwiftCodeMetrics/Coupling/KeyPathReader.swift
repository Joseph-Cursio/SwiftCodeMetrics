//
//  KeyPathReader.swift
//  SwiftCodeMetrics
//
//  What a key path names (Spec §7.3 step 4, §9.3 rule 5). The parser ends
//  its root at the first period: `\Shop.Item.name` has the root `Shop` and
//  the components `Item` and `name`.
//

import SwiftSyntax

/// Reads key path expressions.
enum KeyPathReader {
    /// The key path as the cohesion graph reads it; nil when no name comes
    /// first, or when its root is no named type: `\(Int, Int).0`.
    static func keyPath(_ node: KeyPathExprSyntax) -> RawKeyPath? {
        let members = members(of: node)
        let root = node.root.flatMap { TypeSpelling.spelled(unwrapped($0)) }
        guard members.isEmpty == false, node.root == nil || root != nil else {
            return nil
        }
        return RawKeyPath(
            root: root,
            members: members,
            offset: node.positionAfterSkippingLeadingTrivia.utf8Offset
        )
    }

    /// For a key path's root type: the names after it, which may name nested
    /// types. Empty for any other type.
    static func members(after type: TypeSyntax) -> [String] {
        var outer = type
        // `\(Shop).Item.name`
        while let element = outer.parent?.as(TupleTypeElementSyntax.self), element.firstName == nil,
              let tuple = element.parent?.parent?.as(TupleTypeSyntax.self), tuple.elements.count == 1 {
            outer = TypeSyntax(tuple)
        }
        return outer.parent?.as(KeyPathExprSyntax.self).map(members(of:)) ?? []
    }

    /// `Shop.Item` for the root of `\(Shop.Item).name`.
    private static func unwrapped(_ type: TypeSyntax) -> TypeSyntax {
        guard let elements = type.as(TupleTypeSyntax.self)?.elements, elements.count == 1,
              let only = elements.first, only.firstName == nil else {
            return type
        }
        return unwrapped(only.type)
    }

    /// The names up to the first subscript or optional component, or after a
    /// root the metatype's `Type` or `Protocol`, whose members are static.
    private static func members(of node: KeyPathExprSyntax) -> [String] {
        var members: [String] = []
        for component in node.components {
            guard case .property(let property) = component.component else {
                break
            }
            let name = SyntaxFacts.name(property.declName.baseName)
            guard node.root == nil || (name != "Type" && name != "Protocol") else {
                break
            }
            members.append(name)
        }
        return members
    }
}
