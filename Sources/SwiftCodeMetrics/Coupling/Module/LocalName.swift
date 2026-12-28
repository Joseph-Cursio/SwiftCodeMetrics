//
//  LocalName.swift
//  SwiftCodeMetrics
//
//  What a name declared in a function's body or closures stands for
//  (Spec §7.3).
//

/// The local declarations of one name in one scope.
struct LocalName {
    /// The scope that declares it.
    let scope: LocalScope
    /// The type, when one is declared.
    var type: TypeKey?
    /// The typealiases, more than one only for `#if` variants.
    var aliases: [TypealiasFact] = []
}
