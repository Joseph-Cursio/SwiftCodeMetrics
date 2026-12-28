//
//  SymbolTable+Locals.swift
//  SwiftCodeMetrics
//
//  Which local type or typealias a name reaches from where it is written
//  (Spec §7.3).
//

extension SymbolTable {
    /// What `name` is declared as in the innermost scope around `context`
    /// that declares it.
    func localName(_ name: String, from context: ResolutionContext) -> LocalName? {
        let names = localNames(name, from: context)
        guard var found = names.first else {
            return nil
        }
        // `#if` variants share a scope; outside the `#if`, a type hides an alias.
        let variants = names.filter { $0.scope.bytes == found.scope.bytes }
        found.type = variants.lazy.compactMap(\.type).first
        found.aliases = variants.flatMap(\.aliases)
        return found
    }

    /// The enclosing types searched before what `scope` declares: the local
    /// ones it isn't in. In a method of a local type, what the method declares
    /// is nearer than the type's nested types; without a scope, all of them are.
    func types(nearerThan scope: LocalScope?, in context: ResolutionContext) -> ArraySlice<TypeKey> {
        context.chain.prefix { type in
            guard type.localTo != nil else {
                return false
            }
            guard let scope, let declaration = declaration(of: type, around: context) else {
                return true
            }
            return scope.bytes.start <= declaration.start
        }
    }

    /// The local type around `context` at a lexical path as written.
    func enclosingLocalType(atPath path: [String], from context: ResolutionContext) -> TypeKey? {
        guard let name = path.first else {
            return nil
        }
        return localNames(name, from: context).lazy.compactMap(\.type)
            .compactMap { type in
                type.localTo.flatMap { self.locals[$0]?[type.path + path.dropFirst()] }
            }
            .first { self.declaration(of: $0, around: context) != nil }
    }

    /// A type's path as code writes it: `Slot.Part` for `Slot #2.Part`.
    func writtenPath(of key: TypeKey) -> [String] {
        guard let owner = key.localTo, let first = key.path.first,
              let name = entries[TypeKey(module: module, path: [first], file: nil, localTo: owner)]?
                  .declarations.first?.local?.name else {
            return key.path
        }
        return [name] + key.path.dropFirst()
    }

    /// Where a type is declared in `file`, for the names its declaration uses.
    func declarationOffset(of key: TypeKey, in file: String) -> Int? {
        entries[key]?.declarations.first { $0.file == file }?.declaration.range.start
    }

    /// The local declarations of a name that `context` sees, innermost scope first.
    private func localNames(_ name: String, from context: ResolutionContext) -> [LocalName] {
        guard let offset = context.offset else {
            return []
        }
        return (localNames[context.file]?[name] ?? [])
            .filter { $0.scope.isVisible(at: offset) && $0.scope.isCompiled(with: context.origin ?? offset) }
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
