//
//  RawKeyPath.swift
//  SwiftCodeMetrics
//
//  A key path's root and the names after it (Spec §9.3 rule 5).
//

/// A key path, as the cohesion graph reads it.
struct RawKeyPath: Codable, Hashable {
    /// The root type as parsed, up to the first period; nil for `\.name`.
    var root: SpelledType?
    /// The names after the root, up to the first subscript, optional or
    /// metatype component. The first ones may name nested types: `\Shop.Item.name`.
    var members: [String]
    /// Where it starts.
    var offset: Int
}
