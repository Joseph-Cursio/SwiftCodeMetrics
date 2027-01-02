//
//  MetricsSteps+Complexity.swift
//  SwiftCodeMetricsSpecs
//
//  Steps about functions: their scores, and where the points come from.
//

import Gherkin
import SwiftCodeMetrics

extension MetricsSteps {
    typealias Functions = Columns<FunctionRecord>
    typealias Points = Columns<Increment>

    /// The columns of a table of functions.
    static let functionColumns = Functions(cells: [
        "function": \.name,
        "cognitive": { Functions.text($0.complexity.cognitive) },
        "decisions": { Functions.text($0.complexity.decisionCount) },
        "McCabe": { Functions.text($0.complexity.mccabe) },
        "SwiftLint": { Functions.text($0.complexity.swiftLintCompatible) },
        "SwiftLint scores it": { Functions.text($0.complexity.swiftLintScoresKind) },
        "has a mistake": { Functions.text($0.complexity.hasSyntaxErrors) },
        "coupling": { String(describing: $0.couplingStatus) },
        "fan-out": { Functions.text($0.fanOut?.fanOut) },
        "on a context's type": { Functions.text($0.fanOut?.fanOutImplicitMember) },
        "on a call's result": { Functions.text($0.fanOut?.fanOutChained) },
        "parameters": { Functions.text($0.parameters?.parameterCount) },
        "with a default": { Functions.text($0.parameters?.defaultedParameterCount) },
        "variadic": { Functions.text($0.parameters?.variadicParameterCount) },
        "inout": { Functions.text($0.parameters?.inoutParameterCount) },
        "closures": { Functions.text($0.parameters?.closureParameterCount) },
        "escaping": { Functions.text($0.parameters?.escapingClosureParameterCount) },
        "globals": { Functions.text($0.commonCoupling?.globals ?? []) },
        "globals that can change": { Functions.text($0.commonCoupling?.mutableGlobals ?? []) },
        "statics": { Functions.text($0.commonCoupling?.statics ?? []) },
        "statics that can change": { Functions.text($0.commonCoupling?.mutableStatics ?? []) },
        "singletons": { Functions.text($0.commonCoupling?.singletons ?? []) }
    ])

    /// The columns of a table of points.
    static let pointColumns = Points(cells: [
        "line": { Points.text($0.line) },
        "column": { Points.text($0.column) },
        "what": { String(describing: $0.rule) },
        "points": { Points.text($0.amount) },
        "for nesting": { Points.text($0.nesting) }
    ])

    /// What the steps call each metric.
    private static let metrics: [(name: String, metric: Increment.Metric)] = [
        ("cognitive", .cognitive),
        ("decision", .decision),
        ("SwiftLint", .swiftLint)
    ]

    /// The score whose points `metric` marks.
    private static func score(_ metric: Increment.Metric, in scores: ComplexityScores) -> Int {
        switch metric {
        case .cognitive:
            scores.cognitive

        case .decision:
            scores.decisionCount

        case .swiftLint:
            scores.swiftLintCompatible
        }
    }

    static func defineComplexity(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the functions are:") { world, context in
            try functionColumns.check(
                world.measuredFunctions(),
                against: context.dataTable(),
                what: "The functions"
            )
        }
        for (name, metric) in metrics {
            try registry.define("the \(name) points of {string} are:") { world, context in
                let function = try world.function(text(context))
                try pointColumns.check(
                    function.complexity.items.filter { $0.metric == metric },
                    against: context.dataTable(),
                    what: "The \(name) points of \(function.name)"
                )
            }
        }
        try registry.define("the points of every function add up to its three scores") { world, _ in
            for function in try world.measuredFunctions() {
                for (name, metric) in metrics {
                    let points = function.complexity.items.filter { $0.metric == metric }.map(\.amount)
                    try expectEqual(
                        points.reduce(0, +),
                        score(metric, in: function.complexity),
                        what: "The sum of the \(name) points of \(function.name)"
                    )
                }
            }
        }
    }
}
