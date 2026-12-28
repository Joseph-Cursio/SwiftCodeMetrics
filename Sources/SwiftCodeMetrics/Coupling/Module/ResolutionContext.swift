//
//  ResolutionContext.swift
//  SwiftCodeMetrics
//
//  Where a name is resolved from: the file, its imports, the enclosing
//  types and the visible generic parameters.
//

/// The position a type name is resolved from.
struct ResolutionContext {
    /// The file, for `private` types and imports.
    let file: String
    /// Modules a qualifier may name: this module, the platform modules and the file's imports.
    let knownModules: Set<String>
    /// Whether the file imports XCTest.
    let importsXCTest: Bool
    /// Whether the file imports Foundation or a module that re-exports it.
    let importsFoundation: Bool
    /// The current type, then each enclosing type.
    let chain: [TypeKey]
    /// Visible generic parameters and associated types.
    let genericParameters: Set<String>
    /// For a function whose own type is unresolved: the types around it,
    /// searched after the chain.
    var enclosingChain: [TypeKey] = []
    /// Where the name is written, which decides the local types and
    /// typealiases it can see; nil sees none.
    var offset: Int?
    /// In a local typealias's target: where the name that led there is
    /// written, whose `#if` clause rules out the other ones.
    var origin: Int?
}
