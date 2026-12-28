//
//  LocalTypeFact.swift
//  SwiftCodeMetrics
//
//  What sets a type declared in a function's body or closures apart
//  (Spec §2.2).
//

/// The names and the scope of a local type.
struct LocalTypeFact: Codable, Hashable {
    /// The type's name as written, without backticks: `Slot`.
    var name: String
    /// Its name in the type's path: `Slot`, or `Slot #2` when an earlier
    /// scope of the function declares a `Slot` too.
    var pathName: String
    /// The scope that declares it.
    var scope: LocalScope
}
