//
//  Columns.swift
//  SwiftCodeMetricsSpecs
//
//  Checks a table whose first row names what to show, so that a feature
//  shows only the values it is about. Every row still has to be there.
//

import Gherkin

/// The columns a table of `Row`s can have, each with the text of its cells.
struct Columns<Row>: Sendable {
    /// How a value that isn't there is written.
    static var nothing: String { "-" }

    /// The text of each column's cell for a row.
    let cells: [String: @Sendable (Row) -> String]

    /// A number, or `-`.
    static func text(_ number: Int?) -> String {
        number.map(String.init) ?? nothing
    }

    /// A list with commas, or `-` for an empty one.
    static func text(_ names: [String]) -> String {
        names.isEmpty ? nothing : names.joined(separator: ", ")
    }

    /// `yes` or `no`.
    static func text(_ flag: Bool) -> String {
        flag ? "yes" : "no"
    }

    /// Throws unless the table has exactly `rows`, in order, in the columns that its first row names.
    func check(_ rows: [Row], against table: DataTable, what: String) throws {
        let header = table.header ?? []
        let columns = try header.map { name in
            guard let cell = cells[name] else {
                let names = cells.keys.sorted().joined(separator: ", ")
                throw StepFailure("There is no column \"\(name)\". There are: \(names).")
            }
            return cell
        }
        let actual = rows.map { row in columns.map { $0(row) } }
        try expectEqual(rows: actual, Array(table.rows.dropFirst()), what: what, header: header)
    }
}
