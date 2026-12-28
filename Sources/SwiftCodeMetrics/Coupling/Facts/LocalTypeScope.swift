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
    /// The declaring file. Functions of two files can have one key.
    var file: String
    /// The bytes of the file that see it.
    var bytes: ByteRange

    /// Whether the type can be named at `context`'s position; a context
    /// without one sees every scope.
    func isVisible(from context: ResolutionContext) -> Bool {
        guard let offset = context.offset else {
            return true
        }
        return file == context.file && bytes.start <= offset && offset < bytes.end
    }
}
