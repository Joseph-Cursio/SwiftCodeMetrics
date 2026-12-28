//
//  LocalTypeName.swift
//  SwiftCodeMetrics
//
//  A local type's name in the record that owns it. Two scopes of one
//  function can each declare it (Spec §2.2).
//

/// A name some scopes of a record declare a type by.
struct LocalTypeName: Hashable {
    /// The owning record or key context.
    let owner: MemberKey
    /// The name, without backticks.
    let name: String
}
