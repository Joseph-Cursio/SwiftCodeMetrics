//
//  StepsDocumentTests.swift
//  SwiftCodeMetricsSpecs
//
//  Specs/STEPS.md is what someone reads before writing a scenario, so it has
//  to list the steps there are, and the columns that their tables can have.
//

import Foundation
import Gherkin
import GherkinTesting
import Testing

@Suite("The list of steps (Specs/STEPS.md)")
struct StepsDocumentTests {
    /// The document's lines.
    private static func lines() throws -> [String] {
        let file = FeatureFiles.specs.appendingPathComponent("STEPS.md")
        return try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
    }

    /// What is in backticks at the start of each row of the tables in `lines`.
    private static func firstCells(_ lines: some Sequence<String>) -> [String] {
        lines.filter { $0.hasPrefix("| `") }.compactMap { line in
            line.dropFirst("| `".count).split(separator: "`").first.map(String.init)
        }
    }

    @Test("it lists every step once, and no other")
    func steps() throws {
        let listed = try Self.firstCells(Self.lines().prefix { $0 != "## Columns" })
        let defined = try MetricsSteps.registry().definitions.map(\.expression.source)
        #expect(listed.sorted() == defined.sorted())
    }

    @Test("it lists every column of every table, and no other")
    func columns() throws {
        let listed = try Self.firstCells(Self.lines().drop { $0 != "## Columns" })
        #expect(listed.sorted() == MetricsSteps.columnNames.sorted())
    }
}
