//
//  SwiftLintParityTests.swift
//  SwiftCodeMetricsTests
//
//  Spec §16: SL equals SwiftLint 0.65.1's `cyclomatic_complexity` for every
//  `func` and `init`, on the fixtures and on three real code bases, with
//  and without `ignores_case_statements`. Skipped when SwiftLint 0.65.1 is
//  missing, and for each corpus that is.
//

import Foundation
import Testing

@Suite("SwiftLint parity (Spec §4.3)", .enabled(if: SwiftLintRunner.isAvailable, "needs swiftlint 0.65.1"))
struct SwiftLintParityTests {
    @Test("the fixtures agree with SwiftLint", arguments: [false, true])
    func fixtures(ignoresCaseStatements: Bool) throws {
        let files = Fixtures.names.map { Fixtures.directory.appendingPathComponent($0).path }
        let result = try ParityCheck.mismatches(in: files, ignoresCaseStatements: ignoresCaseStatements)

        #expect(result.checked >= 30)
        #expect(result.mismatches.isEmpty, "\(result.mismatches.joined(separator: "\n"))")
    }

    @Test("SwiftStats agrees with SwiftLint", .needs(.allStats), arguments: [false, true])
    func stats(ignoresCaseStatements: Bool) throws {
        try expectParity(in: .allStats, ignoresCaseStatements: ignoresCaseStatements)
    }

    @Test("SwiftProjectLint agrees with SwiftLint", .needs(.allProjectLint), arguments: [false, true])
    func projectLint(ignoresCaseStatements: Bool) throws {
        try expectParity(in: .allProjectLint, ignoresCaseStatements: ignoresCaseStatements)
    }

    @Test("swift-collections agrees with SwiftLint", .needs(.allCollections), arguments: [false, true])
    func collections(ignoresCaseStatements: Bool) throws {
        try expectParity(in: .allCollections, ignoresCaseStatements: ignoresCaseStatements)
    }

    private func expectParity(in corpus: Corpus, ignoresCaseStatements: Bool) throws {
        let result = try corpus.withCheckout { root in
            let files = ParityCheck.swiftFiles(under: root)
            return try ParityCheck.mismatches(in: files, ignoresCaseStatements: ignoresCaseStatements)
        }

        #expect(result.checked > 100)
        #expect(result.mismatches.isEmpty, "\(result.mismatches.prefix(40).joined(separator: "\n"))")
    }
}
