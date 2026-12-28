//
//  SymbolTable+Positions.swift
//  SwiftCodeMetrics
//
//  Where a typealias's target resolves from (Spec §7.3).
//

extension SymbolTable {
    /// The context a typealias's target resolves from: its own position, with
    /// the generic parameters of every type around it.
    func position(of alias: TypealiasFact, from context: ResolutionContext) -> ResolutionContext {
        if let local = alias.local {
            return position(of: local, generics: alias.genericParameters, from: context)
        }
        // Only the alias's own surroundings are visible, never the referencing function's locals.
        let localOwners = alias.localTo.map { [$0] } ?? []
        let path = alias.localTo == nil ? alias.typePath : [NameLookup.localMarker] + alias.typePath
        let owner = alias.typePath.isEmpty ? nil : type(atPath: path, from: alias.file, localOwners: localOwners)
        let chain = owner.map(chain(from:)) ?? []
        var generics = Set(alias.genericParameters)
        for key in chain {
            generics.formUnion(entries[key]?.genericParameters ?? [])
        }
        // Module qualifiers in the target are the alias file's: `typealias Plot = Charts.Chart`.
        let imported = importsByFile[alias.file]
        let importsXCTest = imported.map { $0.contains(PlatformModules.xcTest) } ?? context.importsXCTest
        return ResolutionContext(
            file: alias.file,
            knownModules: imported.map { $0.union(PlatformModules.harvested).union([module]) } ?? context.knownModules,
            importsXCTest: importsXCTest,
            importsFoundation: imported.map { $0.isDisjoint(with: PlatformModules.foundationExporters) == false }
                ?? context.importsFoundation,
            chain: chain,
            genericParameters: generics,
            offset: owner.flatMap { declarationOffset(of: $0, in: alias.file) }
        )
    }

    /// The context a local typealias's target resolves from. `context` is in
    /// the alias's scope, so the types around the alias are its outer ones.
    private func position(
        of alias: LocalAliasFact,
        generics: [String],
        from context: ResolutionContext
    ) -> ResolutionContext {
        let chain = Array(context.chain.dropFirst(types(nearerThan: alias.scope, in: context).count))
        let inherited = chain.flatMap { entries[$0]?.genericParameters ?? [] }
        return ResolutionContext(
            file: context.file,
            knownModules: context.knownModules,
            importsXCTest: context.importsXCTest,
            importsFoundation: context.importsFoundation,
            chain: chain,
            genericParameters: Set(generics + alias.genericParameters + inherited),
            enclosingChain: context.enclosingChain,
            offset: alias.offset,
            origin: context.origin ?? context.offset
        )
    }
}
