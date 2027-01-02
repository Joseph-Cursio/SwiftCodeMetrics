//
//  ConstructTableTests.swift
//  SwiftCodeMetricsSpecs
//
//  construct_table.feature says what the table in section 3.2 of Docs/Spec.md
//  says: it has the same rows, with the same kind of cost.
//

import Gherkin
import Testing

@Suite("The construct table and the specification (Docs/Spec.md, section 3.2)")
struct ConstructTableTests {
    /// The rows that no scenario can show.
    private static let rowsLeftOut: [Int: String] = [
        64: "The parser never reads a `then`, which is an experiment in Swift."
    ]

    /// The rows whose cost isn't compared. If one changes in the table, its scenario has to be changed by hand.
    private static let rowsNotCompared: [Int: String] = [
        1: "Its scenario measures whole functions.",
        2: "Its scenario measures whole functions.",
        3: "Its scenario measures whole functions.",
        9: "Its scenario measures whole functions.",
        13: "The table says that it costs what the statement does.",
        28: "Its scenario measures two ternaries at once.",
        47: "Its scenario measures whole functions.",
        50: "It says what belongs to one run of operators, and has no cost of its own.",
        51: "It says where a run of operators ends, and has no cost of its own.",
        58: "It says where a run of operators ends, and has no cost of its own.",
        63: "Its scenario measures whole functions.",
        65: "Its scenario measures whole functions.",
        66: "Its scenario measures whole functions.",
        67: "Its scenario measures whole functions.",
        68: "The table says that it costs what any other loop does."
    ]

    private static let scenarios = SpecificationTests.scenarios("construct_table.feature") { _ in true }

    private static func rows() throws -> [ConstructRow] {
        try SpecificationTests.section("### 3.2", of: SpecificationTests.specification())
            .components(separatedBy: "\n")
            .compactMap(ConstructRow.init)
    }

    /// The numbers of the rows that a scenario's title names, as in "Rows 2 and 3: …".
    private static func rowNumbers(_ pickle: Pickle) -> [Int] {
        pickle.name.prefix { $0 != ":" }.matches(of: #/\d+/#).compactMap { Int($0.output) }
    }

    @Test("every row of the table is in construct_table.feature")
    func everyRow() throws {
        let rows = try Self.rows().map(\.number)
        #expect(!rows.isEmpty)
        #expect(Set(rows).subtracting(Self.rowsLeftOut.keys) == Set(Self.scenarios.flatMap(Self.rowNumbers)))
    }

    @Test("a row has the kind of cost that its scenarios show, and nests what is in it if they say so")
    func costs() throws {
        for row in try Self.rows()
        where Self.rowsLeftOut[row.number] == nil && Self.rowsNotCompared[row.number] == nil {
            let shown = Self.scenarios.filter { Self.rowNumbers($0).contains(row.number) }
            #expect(row.fits(shown.compactMap(ConstructCost.init)), "The cost of row \(row.number), \(row.kind)")

            // No `if` can be put in a ternary. Row 28, a ternary in another one, shows that it nests.
            guard row.number != 27 else {
                continue
            }
            let showsNesting = shown.contains { pickle in
                pickle.steps.contains { $0.text == "an if in the place of … costs 2" }
            }
            #expect(row.nests == showsNesting, "Whether row \(row.number) nests what is in it")
        }
    }
}
