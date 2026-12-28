//
//  LocalAliasFact.swift
//  SwiftCodeMetrics
//
//  Where a typealias in a function's body or closures is declared
//  (Spec §7.3).
//

/// The scope and position of a local typealias.
struct LocalAliasFact: Codable, Hashable {
    /// The scope that declares it.
    var scope: LocalScope
    /// Where it is written, which its target resolves from.
    var offset: Int
    /// Generic parameters its target can name, besides its own.
    var genericParameters: [String]
}
