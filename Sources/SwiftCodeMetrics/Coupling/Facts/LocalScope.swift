//
//  LocalScope.swift
//  SwiftCodeMetrics
//
//  Where a type or typealias declared in a function's body or closures can
//  be named (Spec §2.2, §7.3).
//

/// The scope that declares a local type or typealias.
struct LocalScope: Codable, Hashable {
    /// The bytes of the scope.
    var bytes: ByteRange
    /// The other clauses of each `#if` around the declaration, which are
    /// never compiled with it.
    var otherClauses: [ByteRange]

    /// Whether a name at `offset` can see the declaration.
    func isVisible(at offset: Int) -> Bool {
        bytes.contains(offset) && isCompiled(with: offset)
    }

    /// Whether the declaration can be compiled together with the code at
    /// `offset`: false when that is in another clause of the same `#if`.
    func isCompiled(with offset: Int) -> Bool {
        otherClauses.allSatisfy { $0.contains(offset) == false }
    }
}
