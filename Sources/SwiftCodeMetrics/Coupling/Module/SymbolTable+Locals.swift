//
//  SymbolTable+Locals.swift
//  SwiftCodeMetrics
//
//  Which local type a name reaches from where it is written (Spec §7.3).
//

extension SymbolTable {
    /// The local type that `name` reaches from `context` past its enclosing
    /// types: the one of the innermost scope around the name.
    func localType(_ name: String, from context: ResolutionContext) -> LocalType? {
        localTypes(name, from: context).first
    }

    /// The enclosing types searched before `local`: the local ones it isn't
    /// declared in. In a method of a local type, what the method declares is
    /// nearer than the type's nested types; without a `local`, all of them are.
    func types(nearerThan local: LocalType?, in context: ResolutionContext) -> ArraySlice<TypeKey> {
        context.chain.prefix { type in
            guard type.localTo != nil else {
                return false
            }
            guard let local, let declaration = declaration(of: type, around: context) else {
                return true
            }
            return local.scope.bytes.start <= declaration.start
        }
    }

    /// The local type around `context` at a lexical path as written.
    func enclosingLocalType(atPath path: [String], from context: ResolutionContext) -> TypeKey? {
        guard let name = path.first else {
            return nil
        }
        return localTypes(name, from: context).lazy
            .compactMap { local in
                local.key.localTo.flatMap { self.locals[$0]?[local.key.path + path.dropFirst()] }
            }
            .first { self.declaration(of: $0, around: context) != nil }
    }

    /// A type's path as code writes it: `Slot.Part` for `Slot #2.Part`.
    func writtenPath(of key: TypeKey) -> [String] {
        guard let owner = key.localTo, let first = key.path.first,
              let name = entries[TypeKey(module: module, path: [first], file: nil, localTo: owner)]?
                  .declarations.first?.scope?.name else {
            return key.path
        }
        return [name] + key.path.dropFirst()
    }

    /// Where a type is declared in `file`, for the names its declaration uses.
    func declarationOffset(of key: TypeKey, in file: String) -> Int? {
        entries[key]?.declarations.first { $0.file == file }?.declaration.range.start
    }

    /// The local types of a name that `context` sees, innermost scope first.
    private func localTypes(_ name: String, from context: ResolutionContext) -> [LocalType] {
        guard let offset = context.offset else {
            return []
        }
        return (localTypesByFile[context.file]?[name] ?? [])
            .filter { $0.scope.isVisible(at: offset) }
            .sorted { $0.scope.bytes.start > $1.scope.bytes.start }
    }

    /// The bytes of the declaration of `type` that `context` is in.
    private func declaration(of type: TypeKey, around context: ResolutionContext) -> ByteRange? {
        guard let offset = context.offset else {
            return nil
        }
        let fact = entries[type]?.declarations.first { fact in
            fact.file == context.file && fact.declaration.range.contains(offset)
        }
        return fact?.declaration.range
    }
}
