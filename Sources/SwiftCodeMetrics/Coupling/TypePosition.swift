//
//  TypePosition.swift
//  SwiftCodeMetrics
//
//  Whether an uppercase name in an expression is written where a type goes
//  (Spec §7.3). The parser reads `[Release].self`, `[Release]()`,
//  `Release?.self`, `(Release, Int).self` and `[(Release) -> Void]()` as
//  plain array, optional-chaining, tuple and sequence expressions, so a name
//  inside such sugar is a type name when the whole of it could be a type
//  and a member or a call follows.
//

import SwiftSyntax

/// How sure the syntax is that a name in an expression names a type.
enum TypePosition {
    /// `Name.member`, `Name<Int>`, `[Name].self`, `[Name]()`.
    case candidate
    /// `[Name].member` or `Name?.member`, whose `Name` may be a constant
    /// from another module: a type only if this module declares it.
    case declaredOnly
    /// Anywhere else: a value.
    case value

    /// The position of `node`.
    static func of(_ node: DeclReferenceExprSyntax) -> Self {
        var child = ExprSyntax(node)
        var isSugared = false
        while true {
            if let access = child.parent?.as(MemberAccessExprSyntax.self), access.base?.id == child.id {
                guard isSugared else {
                    return .candidate
                }
                return position(of: child, before: access.declName)
            }
            if let specialized = child.parent?.as(GenericSpecializationExprSyntax.self) {
                return specialized.expression.id == child.id ? .candidate : .value
            }
            if isSugared, let call = child.parent?.as(FunctionCallExprSyntax.self) {
                return call.calledExpression.id == child.id ? .candidate : .value
            }
            guard let sugar = enclosingExpression(child), isTypeSugar(sugar, allowsLowercase: true) else {
                return .value
            }
            child = sugar
            isSugared = true
        }
    }

    /// The position of a name in the sugar `base`, by the member after it:
    /// `self` and `init` follow only a type, as does an optional's `none`
    /// or `some`, and a nested type unless `base` is optional
    /// (`SHARED?.URL`). In the last case, and before any other member, a
    /// lowercase name (`(flags & MASK).description`) shows a value.
    private static func position(of base: ExprSyntax, before member: DeclReferenceExprSyntax) -> Self {
        let name = SyntaxFacts.name(member.baseName)
        let isOptional = base.is(OptionalChainingExprSyntax.self)
        if name == "self" || name == "init" || isOptional && (name == "none" || name == "some") {
            return .candidate
        }
        guard isTypeSugar(base, allowsLowercase: false) else {
            return .value
        }
        return isOptional == false && CalleeReader.startsUppercase(name) ? .candidate : .declaredOnly
    }

    /// The expression around `expression`, past the lists and elements
    /// between the two; nil when a statement or a clause comes first.
    private static func enclosingExpression(_ expression: ExprSyntax) -> ExprSyntax? {
        var current = expression.parent
        while let ancestor = current {
            switch ancestor.kind {
            case .arrayElement, .arrayElementList, .dictionaryElement, .dictionaryElementList:
                current = ancestor.parent

            case .exprList, .labeledExpr, .labeledExprList:
                current = ancestor.parent

            default:
                return ancestor.as(ExprSyntax.self)
            }
        }
        return nil
    }

    /// Whether `expression` could be a type written with sugar, each part of
    /// it a type in turn. `allowsLowercase` takes `pid_t` for a type too.
    private static func isTypeSugar(_ expression: ExprSyntax, allowsLowercase: Bool) -> Bool {
        let parts = listedParts(of: expression) + operatorParts(of: expression)
        return parts.isEmpty == false && parts.allSatisfy { isType($0, allowsLowercase: allowsLowercase) }
    }

    /// The parts of `[A]`, `[A: B]` or `(A, B)`; none for anything else, an
    /// array of several elements included.
    private static func listedParts(of expression: ExprSyntax) -> [ExprSyntax] {
        if let array = expression.as(ArrayExprSyntax.self) {
            return array.elements.count == 1 ? array.elements.map(\.expression) : []
        }
        if let dictionary = expression.as(DictionaryExprSyntax.self),
           let elements = dictionary.content.as(DictionaryElementListSyntax.self) {
            return elements.count == 1 ? elements.flatMap { [$0.key, $0.value] } : []
        }
        return expression.as(TupleExprSyntax.self)?.elements.map(\.expression) ?? []
    }

    /// The parts of `A?`, `A...` (a variadic parameter), `(A) -> B`, `A & B`,
    /// `repeat A` or `each A`; none for anything else.
    private static func operatorParts(of expression: ExprSyntax) -> [ExprSyntax] {
        if let chained = expression.as(OptionalChainingExprSyntax.self) {
            return [chained.expression]
        }
        if let postfix = expression.as(PostfixOperatorExprSyntax.self) {
            return postfix.operator.text == "..." ? [postfix.expression] : []
        }
        if let infix = expression.as(InfixOperatorExprSyntax.self) {
            return isTypeOperator(infix.operator) ? [infix.leftOperand, infix.rightOperand] : []
        }
        if let sequence = expression.as(SequenceExprSyntax.self) {
            // Operands and operators alternate, and an operator is no type.
            return sequence.elements.filter { isTypeOperator($0) == false }
        }
        if let expansion = expression.as(PackExpansionExprSyntax.self) {
            return [expansion.repetitionPattern]
        }
        return expression.as(PackElementExprSyntax.self).map { [$0.pack] } ?? []
    }

    /// Whether `expression` could be a type, by its shape and the case of
    /// its names.
    private static func isType(_ expression: ExprSyntax, allowsLowercase: Bool) -> Bool {
        if let reference = expression.as(DeclReferenceExprSyntax.self) {
            return reference.argumentNames == nil && (allowsLowercase || startsUppercase(reference))
        }
        if let access = expression.as(MemberAccessExprSyntax.self), let base = access.base {
            // `kit.Release`: a module's name may start with a lowercase letter.
            return (allowsLowercase || startsUppercase(access.declName))
                && (base.is(DeclReferenceExprSyntax.self) || isType(base, allowsLowercase: allowsLowercase))
        }
        if let specialized = expression.as(GenericSpecializationExprSyntax.self) {
            return isType(specialized.expression, allowsLowercase: allowsLowercase)
        }
        if let tuple = expression.as(TupleExprSyntax.self), tuple.elements.isEmpty {
            return true
        }
        return expression.is(TypeExprSyntax.self) || expression.is(DiscardAssignmentExprSyntax.self)
            || isTypeSugar(expression, allowsLowercase: allowsLowercase)
    }

    /// Whether a name starts with an uppercase letter.
    private static func startsUppercase(_ name: DeclReferenceExprSyntax) -> Bool {
        CalleeReader.startsUppercase(SyntaxFacts.name(name.baseName))
    }

    /// Whether `expression` is an operator types are written with: an arrow
    /// or `&`.
    private static func isTypeOperator(_ expression: ExprSyntax) -> Bool {
        expression.is(ArrowExprSyntax.self) || expression.as(BinaryOperatorExprSyntax.self)?.operator.text == "&"
    }
}
