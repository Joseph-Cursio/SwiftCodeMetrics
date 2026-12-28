//
//  DeclarationRenderer.swift
//  SwiftCodeMetrics
//
//  Renders the declaration part of a function key (PRD §6.1): everything
//  Swift lets overloads differ by — `static`/`class`, operator fixity, name,
//  generic signature and constraints, external labels and parameter types,
//  effects and return type — and nothing they can't, such as internal
//  parameter names, default values or the body.
//

import SwiftSyntax

/// Builds the declaration text that identifies a function among its siblings.
enum DeclarationRenderer {
    /// `[static ][prefix ]func name<T>(label: Type) async throws -> R where …`
    static func function(_ node: FunctionDeclSyntax) -> String {
        let parameters = node.signature.parameterClause.parameters.map { parameter in
            Self.parameter(label: parameter.firstName.text, type: parameter.type, ellipsis: parameter.ellipsis)
        }
        let head = typeLevelPrefix(node.modifiers) + fixityPrefix(node.modifiers) + "func " + node.name.text
        return join(
            head + generics(node.genericParameterClause) + "(" + parameters.joined(separator: ", ") + ")",
            node.signature.effectSpecifiers.map(CanonicalText.render),
            node.signature.returnClause.map(CanonicalText.render),
            node.genericWhereClause.map(CanonicalText.render)
        )
    }

    /// `init[?]<T>(label: Type) async throws where …`
    static func initializer(_ node: InitializerDeclSyntax) -> String {
        let parameters = node.signature.parameterClause.parameters.map { parameter in
            Self.parameter(label: parameter.firstName.text, type: parameter.type, ellipsis: parameter.ellipsis)
        }
        let head = "init" + (node.optionalMark?.text ?? "")
        return join(
            head + generics(node.genericParameterClause) + "(" + parameters.joined(separator: ", ") + ")",
            node.signature.effectSpecifiers.map(CanonicalText.render),
            node.genericWhereClause.map(CanonicalText.render)
        )
    }

    /// `[static ]subscript<T>(_: Int) -> R where …`. A subscript parameter has
    /// an external label only when it is written with two names.
    static func subscriptDeclaration(_ node: SubscriptDeclSyntax) -> String {
        let parameters = node.parameterClause.parameters.map { parameter in
            let label = parameter.secondName == nil ? "_" : parameter.firstName.text
            return Self.parameter(label: label, type: parameter.type, ellipsis: parameter.ellipsis)
        }
        return join(
            typeLevelPrefix(node.modifiers) + "subscript" + generics(node.genericParameterClause)
                + "(" + parameters.joined(separator: ", ") + ")",
            CanonicalText.render(node.returnClause),
            node.genericWhereClause.map(CanonicalText.render)
        )
    }

    /// `[static ]var name[: Type]`: the property an accessor belongs to.
    static func property(_ binding: PatternBindingSyntax, modifiers: DeclModifierListSyntax?) -> String {
        let prefix = modifiers.map(typeLevelPrefix) ?? ""
        let name = CanonicalText.render(binding.pattern)
        let type = binding.typeAnnotation.map { ": " + CanonicalText.render($0.type) } ?? ""
        return prefix + "var " + name + type
    }

    /// `[static ]let name[: Type] = <initializer>`: the context for
    /// declarations inside a stored property's or global's initialiser.
    static func initializerContext(_ binding: PatternBindingSyntax, variable: VariableDeclSyntax?) -> String {
        let prefix = variable.map { typeLevelPrefix($0.modifiers) } ?? ""
        let specifier = variable?.bindingSpecifier.text ?? "var"
        let type = binding.typeAnnotation.map { ": " + CanonicalText.render($0.type) } ?? ""
        return prefix + specifier + " " + CanonicalText.render(binding.pattern) + type + " = <initializer>"
    }

    /// The key context of a declaration's attribute arguments: `var volume:
    /// Int <attributes>` for a member variable or global, `case one, two
    /// <attributes>` for enum cases, `associatedtype Item <attributes>`, and
    /// `<attributes>` for a type or extension, whose own scope is already
    /// open. Nil for other declarations: a function's attributes are in its
    /// record, and a requirement's or a typealias's aren't walked. Nil too
    /// for an attribute list nested in a `#if` clause, which the outermost
    /// list's context already covers.
    static func attributeContext(of list: AttributeListSyntax) -> (declaration: String, isFileScoped: Bool)? {
        if let variable = list.parent?.as(VariableDeclSyntax.self), SyntaxFacts.isMemberOrGlobal(variable) {
            let bindings = variable.bindings.map { binding in
                let type = binding.typeAnnotation.map { ": " + CanonicalText.render($0.type) } ?? ""
                return CanonicalText.render(binding.pattern) + type
            }
            let declaration = typeLevelPrefix(variable.modifiers) + variable.bindingSpecifier.text + " "
                + bindings.joined(separator: ", ") + " <attributes>"
            return (declaration, SyntaxFacts.isFileScoped(variable.modifiers))
        }
        if let cases = list.parent?.as(EnumCaseDeclSyntax.self) {
            return ("case " + cases.elements.map(\.name.text).joined(separator: ", ") + " <attributes>", false)
        }
        if let associated = list.parent?.as(AssociatedTypeDeclSyntax.self) {
            return ("associatedtype " + associated.name.text + " <attributes>", false)
        }
        if list.parent?.asProtocol(DeclGroupSyntax.self) != nil {
            return ("<attributes>", false)
        }
        return nil
    }

    /// `case circle <default>`: the key context of an enum case's
    /// associated-value default, or nil for any other initializer.
    static func caseDefaultContext(_ initializer: InitializerClauseSyntax) -> String? {
        guard initializer.parent?.is(EnumCaseParameterSyntax.self) == true,
              let element = initializer.ancestorOrSelf(mapping: { $0.as(EnumCaseElementSyntax.self) }) else {
            return nil
        }
        return "case " + element.name.text + " <default>"
    }

    /// `<owner> { <accessor> }`, for example `var count: Int { get }`.
    static func accessor(owner: String, kind: String) -> String {
        owner.isEmpty ? "{ \(kind) }" : "\(owner) { \(kind) }"
    }

    /// `static ` or `class ` when the declaration is type-level.
    static func typeLevelPrefix(_ modifiers: DeclModifierListSyntax) -> String {
        if modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) }) {
            return "static "
        }
        if modifiers.contains(where: { $0.name.tokenKind == .keyword(.class) }) {
            return "class "
        }
        return ""
    }

    /// `prefix `, `postfix ` or `infix ` for operator functions.
    private static func fixityPrefix(_ modifiers: DeclModifierListSyntax) -> String {
        let fixities: [(keyword: Keyword, text: String)] = [
            (.prefix, "prefix"), (.postfix, "postfix"), (.infix, "infix")
        ]
        for fixity in fixities where modifiers.contains(where: { $0.name.tokenKind == .keyword(fixity.keyword) }) {
            return fixity.text + " "
        }
        return ""
    }

    /// `label: Type` or `label: Type...`.
    private static func parameter(label: String, type: TypeSyntax, ellipsis: TokenSyntax?) -> String {
        label + ": " + CanonicalText.render(type) + (ellipsis == nil ? "" : "...")
    }

    /// The canonical generic parameter clause, or nothing.
    private static func generics(_ clause: GenericParameterClauseSyntax?) -> String {
        clause.map(CanonicalText.render) ?? ""
    }

    /// The non-nil, non-empty parts joined by spaces.
    private static func join(_ parts: String?...) -> String {
        parts.compactMap(\.self).filter { $0.isEmpty == false }.joined(separator: " ")
    }
}
