//
//  TypeSpelling.swift
//  SwiftCodeMetrics
//
//  Reads type syntax as names: dotted components with generic arguments
//  stripped and sugar mapped (Spec §2.2, §7.3), and the closure shape of a
//  parameter type (Spec §8.3).
//

import SwiftSyntax

/// Names and shapes of type syntax.
enum TypeSpelling {
    /// The type inside plain parentheses: `Item` for `(Item)` and `((Item))`.
    /// A tuple of several types, or none, is itself.
    static func unwrapped(_ type: TypeSyntax) -> TypeSyntax {
        guard let elements = type.as(TupleTypeSyntax.self)?.elements, elements.count == 1,
              let only = elements.first, only.firstName == nil else {
            return type
        }
        return unwrapped(only.type)
    }

    /// A type's text without parentheses around names: `Outer.Item` for
    /// `(Outer).Item`, `Box<Item>` for `Box<(Item)>`. Others can mean
    /// something, as in `(any Shape)?`, and stay.
    static func text(_ type: TypeSyntax) -> String {
        CanonicalText.render(tokens: unwrapped(type).tokens(viewMode: .sourceAccurate).filter { token in
            guard let tuple = token.parent?.as(TupleTypeSyntax.self) else {
                return true
            }
            let inside = unwrapped(TypeSyntax(tuple))
            return inside.is(IdentifierTypeSyntax.self) == false && inside.is(MemberTypeSyntax.self) == false
        })
    }

    /// The named type `type` spells, or nil for a function, tuple or other unnamed type.
    static func spelled(_ written: TypeSyntax) -> SpelledType? {
        let type = unwrapped(written)
        if let wrapped = type.as(SomeOrAnyTypeSyntax.self) {
            return spelled(wrapped.constraint)
        }
        if let attributed = type.as(AttributedTypeSyntax.self) {
            return spelled(attributed.baseType)
        }
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            // A placeholder (`[String: _]`, SE-0315) names no type.
            guard identifier.name.tokenKind != .wildcard else {
                return nil
            }
            return SpelledType(
                components: [SyntaxFacts.name(identifier.name)],
                moduleSelector: SyntaxFacts.module(identifier.moduleSelector)
            )
        }
        if let member = type.as(MemberTypeSyntax.self), let base = spelled(member.baseType) {
            return SpelledType(
                components: base.components + [SyntaxFacts.name(member.name)],
                moduleSelector: base.moduleSelector
            )
        }
        if type.is(ArrayTypeSyntax.self) {
            return SpelledType(components: ["Array"], moduleSelector: nil)
        }
        if type.is(InlineArrayTypeSyntax.self) {
            return SpelledType(components: ["InlineArray"], moduleSelector: nil)
        }
        if type.is(DictionaryTypeSyntax.self) {
            return SpelledType(components: ["Dictionary"], moduleSelector: nil)
        }
        if type.is(OptionalTypeSyntax.self) || type.is(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
            return SpelledType(components: ["Optional"], moduleSelector: nil)
        }
        return nil
    }

    /// The named types an inheritance entry spells: one, or each member of
    /// a composition (`class Card: Base & Themed` names Base, then Themed).
    static func spelledMembers(_ written: TypeSyntax) -> [SpelledType] {
        let type = unwrapped(written)
        if let composition = type.as(CompositionTypeSyntax.self) {
            return composition.elements.flatMap { spelledMembers($0.type) }
        }
        return spelled(type).map { [$0] } ?? []
    }

    /// Whether `type` passes a generic typealias's parameters straight through,
    /// in order, binding nothing: `Box<T>` under `typealias Handler<T>`.
    static func isPassThrough(_ written: TypeSyntax, parameters: [String]) -> Bool {
        let type = unwrapped(written)
        let sugared = sugarArguments(type)
        if sugared.isEmpty == false {
            return sugared == parameters
        }
        let arguments: GenericArgumentClauseSyntax?
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            arguments = identifier.genericArgumentClause
        } else if let member = type.as(MemberTypeSyntax.self) {
            let baseTokens = member.baseType.tokens(viewMode: .sourceAccurate)
            guard baseTokens.contains(where: { $0.tokenKind == .leftAngle }) == false else {
                return false
            }
            arguments = member.genericArgumentClause
        } else {
            return false
        }
        guard parameters.isEmpty == false, let arguments else {
            return false
        }
        return arguments.arguments.map { argument in
            argument.argument.as(TypeSyntax.self).map(text) ?? argument.argument.trimmedDescription
        } == parameters
    }

    /// The written arguments of sugar: `[T]`, `[K: V]`, `T?`; empty for other types.
    private static func sugarArguments(_ type: TypeSyntax) -> [String] {
        if let array = type.as(ArrayTypeSyntax.self) {
            return [text(array.element)]
        }
        if let dictionary = type.as(DictionaryTypeSyntax.self) {
            return [text(dictionary.key), text(dictionary.value)]
        }
        if let optional = type.as(OptionalTypeSyntax.self) {
            return [text(optional.wrappedType)]
        }
        return []
    }

    /// Whether a parameter type is a closure, before typealias expansion.
    static func closureShape(_ type: TypeSyntax) -> ClosureShape {
        var current = unwrapped(type)
        var isEscaping = false
        var isOptional = false
        while true {
            if current.is(FunctionTypeSyntax.self) {
                return .function(escaping: isEscaping || isOptional)
            }
            if let attributed = current.as(AttributedTypeSyntax.self) {
                isEscaping = isEscaping || attributed.attributes.contains { element in
                    element.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "escaping"
                }
                current = unwrapped(attributed.baseType)
            } else if let optional = current.as(OptionalTypeSyntax.self) {
                isOptional = true
                current = unwrapped(optional.wrappedType)
            } else if let forced = current.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
                isOptional = true
                current = unwrapped(forced.wrappedType)
            } else if let named = spelled(current),
                      current.is(IdentifierTypeSyntax.self) || current.is(MemberTypeSyntax.self) {
                return .named(named, escaping: isOptional || isEscaping)
            } else {
                return .other
            }
        }
    }

    /// Whether a parameter type is `inout`.
    static func isInout(_ type: TypeSyntax) -> Bool {
        guard let attributed = unwrapped(type).as(AttributedTypeSyntax.self) else {
            return false
        }
        return attributed.specifiers.contains { specifier in
            specifier.as(SimpleTypeSpecifierSyntax.self)?.specifier.tokenKind == .keyword(.inout)
        }
    }

    /// The named members of a composition `P & Q`, attributes unwrapped;
    /// empty for any other type.
    static func compositionMembers(_ written: TypeSyntax) -> [SpelledType] {
        let type = unwrapped(written)
        if let attributed = type.as(AttributedTypeSyntax.self) {
            return compositionMembers(attributed.baseType)
        }
        // `typealias Deps = any HasAPI & HasStore`.
        if let existential = type.as(SomeOrAnyTypeSyntax.self) {
            return compositionMembers(existential.constraint)
        }
        guard let composition = type.as(CompositionTypeSyntax.self) else {
            return []
        }
        // `(HasAPI & HasStore) & HasCache` names three.
        return composition.elements.flatMap { spelledMembers($0.type) }
    }

    /// The names a generic parameter clause declares.
    static func names(of clause: GenericParameterClauseSyntax?) -> [String] {
        clause?.parameters.map { SyntaxFacts.name($0.name) } ?? []
    }
}
