//
//  LocalType.swift
//  SwiftCodeMetrics
//
//  A local type and where it can be named (Spec §7.3).
//

/// A type declared directly in a function's body or closures.
struct LocalType {
    /// The type.
    let key: TypeKey
    /// The scope that declares it.
    let scope: LocalTypeScope
}
