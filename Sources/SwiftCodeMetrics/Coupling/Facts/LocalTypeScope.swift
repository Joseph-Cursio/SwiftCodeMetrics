//
//  LocalTypeScope.swift
//  SwiftCodeMetrics
//
//  Where a type declared in a function's body or closures can be named
//  (Spec §2.2, §7.3).
//

/// The scope that declares a local type.
struct LocalTypeScope: Codable, Hashable {
    /// The type's name as written, without backticks: `Slot`.
    var name: String
    /// Its name in the type's path: `Slot`, or `Slot #2` when an earlier
    /// scope of the function declares a `Slot` too.
    var pathName: String
    /// The bytes of the scope.
    var bytes: ByteRange
    /// The other clauses of each `#if` around the declaration, which are
    /// never compiled with it.
    var otherClauses: [ByteRange]

    /// Whether a name at `offset` can see the type.
    func isVisible(at offset: Int) -> Bool {
        bytes.contains(offset) && otherClauses.allSatisfy { $0.contains(offset) == false }
    }
}
