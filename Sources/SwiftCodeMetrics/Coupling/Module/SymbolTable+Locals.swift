//
//  SymbolTable+Locals.swift
//  SwiftCodeMetrics
//
//  Which local type a name reaches from where it is written (Spec §7.3).
//

extension SymbolTable {
    /// The local type that `name` reaches from `context`: in the nearest
    /// record that has one, the innermost scope around the name.
    func localType(_ name: String, from context: ResolutionContext) -> TypeKey? {
        localType(atPath: [name], from: context)
    }

    /// The local type at a path as written in `context`.
    func localType(atPath path: [String], from context: ResolutionContext) -> TypeKey? {
        guard let name = path.first else {
            return nil
        }
        for owner in context.localOwners {
            let scopes = (localScopes[owner]?[name] ?? []).filter { $0.isVisible(from: context) }
            let innermost = scopes.max { $0.bytes.start < $1.bytes.start }
            if let innermost, let key = locals[owner]?[[innermost.pathName] + path.dropFirst()] {
                return key
            }
        }
        return nil
    }

    /// A type's path as code writes it: `Slot.Part` for `Slot #2.Part`.
    func writtenPath(of key: TypeKey) -> [String] {
        guard let owner = key.localTo, let first = key.path.first,
              let scope = localScopes[owner]?.values.joined().first(where: { $0.pathName == first }) else {
            return key.path
        }
        return [scope.name] + key.path.dropFirst()
    }

    /// Where a type is declared in `file`, for the names its declaration uses.
    func declarationOffset(of key: TypeKey, in file: String) -> Int? {
        entries[key]?.declarations.first { $0.file == file }?.declaration.range.start
    }
}
