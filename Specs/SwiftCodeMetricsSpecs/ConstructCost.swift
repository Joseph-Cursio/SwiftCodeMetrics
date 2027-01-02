//
//  ConstructCost.swift
//  SwiftCodeMetricsSpecs
//
//  What a scenario in construct_table.feature says that its code costs.
//

import Gherkin

/// What a scenario says that its code costs, by itself and inside a closure.
struct ConstructCost {
    let alone: Int
    let nested: Int
    /// The cost is that of the branch or loop that the construct is part of.
    let isOfBranch: Bool

    /// The points that don't grow with nesting. The one point of a branch or a loop does grow.
    var flat: Int { alone - (nested - alone) }

    /// Nothing if the scenario doesn't give both costs.
    init?(_ pickle: Pickle) {
        func cost(_ step: Regex<(Substring, Substring)>) -> Int? {
            pickle.steps.compactMap { $0.text.wholeMatch(of: step).flatMap { Int($0.output.1) } }.first
        }
        guard let first = cost(#/it costs (\d+) by itself/#),
              let second = cost(#/it costs (\d+) inside a closure/#) else {
            return nil
        }
        alone = first
        nested = second
        isOfBranch = pickle.name.contains("adds nothing to the 1 of its branch or loop")
    }
}
