//
//  RawName.swift
//  SwiftCodeMetrics
//
//  An unqualified value name that is not a callee (Spec §7.2).
//

/// A bare name and its lookup results.
struct RawName: Codable, Hashable {
    /// The name.
    var name: String
    /// Lookup results, innermost first.
    var lookup: [StoredLookupResult]
    /// Where it starts.
    var offset: Int
    /// Whether it is written where a type goes (`TypePosition`), so that an
    /// uppercase name is a type-name candidate (Spec §7.3).
    var isTypePosition: Bool
    /// For a name in type position that may also be a constant's
    /// (`[Release].load()`): it is a value unless this module declares the type.
    var mustBeDeclared = false
    /// Whether it is a compound reference `f(y:)`, which names one overload.
    var isCompound = false
    /// A compound reference's labels.
    var labels: [String] = []
}
