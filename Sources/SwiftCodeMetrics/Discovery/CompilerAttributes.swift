//
//  CompilerAttributes.swift
//  SwiftCodeMetrics
//
//  The compiler's declaration attributes that could be taken for a type's
//  name. They name no type, so Spec §9.4 excludes them from coupling.
//

import SwiftSyntax

/// Built-in attributes: the uppercase ones, and the lowercase ones a stored
/// property can have. Those with a leading underscore (`@_spi`) are left out,
/// as no module is likely to name a type like one.
enum CompilerAttributes {
    private static let names: Set<String> = [
        "GKInspectable",
        "IBAction",
        "IBDesignable",
        "IBInspectable",
        "IBOutlet",
        "IBSegueAction",
        "NSApplicationMain",
        "NSCopying",
        "NSManaged",
        "UIApplicationMain",
        "abi",
        "available",
        "const",
        "constInitialized",
        "diagnose",
        "exclusivity",
        "export",
        "inline",
        "noDerivative",
        "nonobjc",
        "objc",
        "preconcurrency",
        "safe",
        "section",
        "unsafe",
        "usableFromInline",
        "used",
        "warn"
    ]

    /// Whether `attribute` is built in. The compiler takes these names for
    /// its own even in backticks and beside a type of that name; only a
    /// qualified name (`@Lib.safe`) reaches the type.
    static func contains(_ attribute: AttributeSyntax) -> Bool {
        guard let name = attribute.attributeName.as(IdentifierTypeSyntax.self), name.moduleSelector == nil else {
            return false
        }
        return names.contains(SyntaxFacts.name(name.name))
    }
}
