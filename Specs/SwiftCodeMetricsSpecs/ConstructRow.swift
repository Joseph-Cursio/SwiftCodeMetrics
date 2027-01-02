//
//  ConstructRow.swift
//  SwiftCodeMetricsSpecs
//
//  A row of the construct table in section 3.2 of Docs/Spec.md.
//

import Foundation

/// A row of the table: its number, its kind of cost, and whether it costs more when nested and nests what is in it.
struct ConstructRow {
    let number: Int
    let kind: String
    let costsMoreNested: Bool
    let nests: Bool

    /// Nothing if the line isn't a row with a number.
    init?(_ line: String) {
        let cells = #/\| (?<number>\d+) \|[^|]*\| (?<kind>\w+)[^|]*\| (?<costsMore>\w+)[^|]*\| (?<nests>\w+)/#
        guard let match = line.replacingOccurrences(of: "\\|", with: "").prefixMatch(of: cells),
              let first = Int(match.number) else {
            return nil
        }
        number = first
        kind = String(match.kind)
        costsMoreNested = match.costsMore == "yes"
        nests = match.nests == "yes"
    }

    /// Whether the scenarios of this row give costs of its kind.
    func fits(_ costs: [ConstructCost]) -> Bool {
        guard !costs.isEmpty, costsMoreNested == (kind == "structural") else {
            return false
        }
        switch kind {
        case "structural":
            return costs.allSatisfy { $0.nested > $0.alone && $0.flat == 0 && !$0.isOfBranch }

        case "hybrid", "fundamental":
            return costs.allSatisfy { $0.flat > 0 }

        case "none":
            // One is enough: another may show an operator inside the construct, which has a cost of its own.
            return costs.contains { $0.nested == 0 || ($0.isOfBranch && $0.flat == 0) }

        default:
            return false
        }
    }
}
