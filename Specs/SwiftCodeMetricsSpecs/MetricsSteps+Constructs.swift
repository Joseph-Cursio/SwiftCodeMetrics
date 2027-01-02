//
//  MetricsSteps+Constructs.swift
//  SwiftCodeMetricsSpecs
//
//  Steps about one piece of code: what it costs by itself, what it costs
//  inside something else, and what it adds to the code inside it.
//

import Gherkin
import SwiftCodeMetrics

extension MetricsSteps {
    /// What stands for the code inside a construct.
    private static let place = "…"

    static func defineConstructs(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the code:") { world, context in
            world.construct = try context.docString().content
        }
        try registry.define("it costs {int} by itself") { world, context in
            try expectEqual(.int(try cost(world)), context.arguments[0], what: "The cognitive complexity")
        }
        try registry.define("it costs {int} inside a closure") { world, context in
            try expectEqual(.int(try cost(world, around: ("run { ", " }"))), context.arguments[0], what: "The cost")
        }
        try registry.define("an if in the place of … costs {int}") { world, context in
            try expect(world.construct?.contains(place) == true, "The code has no … in it.")
            let filled = try cost(world, inside: "if inner {}")
            try expectEqual(.int(filled - (try cost(world))), context.arguments[0], what: "The cost of the `if`")
        }
    }

    /// The cognitive complexity of a function that holds the scenario's code, and nothing else that costs anything.
    private static func cost(
        _ world: SpecWorld,
        around: (before: String, after: String) = ("", ""),
        inside: String = ""
    ) throws -> Int {
        guard let construct = world.construct else {
            throw StepFailure("No code was given.")
        }
        let code = construct.replacingOccurrences(of: place, with: inside)
        let source = "func measured() async throws {\n\(around.before)\n\(code)\n\(around.after)\n}"
        let file = try SpecWorld.file("File.swift", source, hasMistake: false)
        let functions = SwiftCodeMetrics.functionMetrics(of: file).functions
        guard let function = functions.first(where: { $0.name == "measured()" }) else {
            throw StepFailure("The function wasn't found.")
        }
        return function.complexity.cognitive
    }
}
