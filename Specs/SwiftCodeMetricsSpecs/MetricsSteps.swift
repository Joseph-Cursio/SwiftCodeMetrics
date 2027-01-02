//
//  MetricsSteps.swift
//  SwiftCodeMetricsSpecs
//
//  The step definitions. Specs/STEPS.md lists their phrases, and says what
//  each one means to a reader.
//

import Gherkin
import SwiftCodeMetrics

/// Every step that a feature can use.
enum MetricsSteps {
    /// The options a scenario can turn on.
    private static let switches: [String: WritableKeyPath<ComplexityOptions, Bool> & Sendable] = [
        "decisionCountIgnoresTrivialSwitches": \.decisionCountIgnoresTrivialSwitches,
        "swiftLintIgnoresCaseStatements": \.swiftLintIgnoresCaseStatements
    ]

    /// The names of all the columns, one table after another.
    static var columnNames: [String] {
        [
            Array(functionColumns.cells.keys), Array(pointColumns.cells.keys), Array(callColumns.cells.keys),
            Array(nameColumns.cells.keys), Array(edgeColumns.cells.keys), Array(typeColumns.cells.keys),
            Array(groupColumns.cells.keys), Array(moduleColumns.cells.keys)
        ]
        .flatMap(\.self)
    }

    /// All the definitions.
    static func registry() throws -> StepRegistry<SpecWorld> {
        var registry = StepRegistry<SpecWorld>()
        try defineCode(in: &registry)
        try defineMeasuring(in: &registry)
        try defineVersions(in: &registry)
        try defineComplexity(in: &registry)
        try defineConstructs(in: &registry)
        try defineCoupling(in: &registry)
        try defineTypes(in: &registry)
        try defineModules(in: &registry)
        return registry
    }

    /// The text that the step's first parameter gave.
    static func text(_ context: StepContext) throws -> String {
        guard let value = context.arguments.first else {
            throw StepFailure("\"\(context.step.text)\" has no parameter.")
        }
        return value.text
    }

    private static func defineCode(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the Swift file:") { world, context in
            world.files.append(try SpecWorld.file("File.swift", context.docString().content, hasMistake: false))
        }
        try registry.define("the Swift file {string}:") { world, context in
            world.files.append(try SpecWorld.file(text(context), context.docString().content, hasMistake: false))
        }
        try registry.define("the Swift file, which has a mistake in it:") { world, context in
            world.files.append(try SpecWorld.file("File.swift", context.docString().content, hasMistake: true))
        }
        try registry.define("the module {word}, whose file is:") { world, context in
            let file = try SpecWorld.file("File.swift", context.docString().content, hasMistake: false)
            world.modules.append(ModuleInput(name: try text(context), files: [file], isTest: false))
        }
        try registry.define("the test module {word}, whose file is:") { world, context in
            let file = try SpecWorld.file("File.swift", context.docString().content, hasMistake: false)
            world.modules.append(ModuleInput(name: try text(context), files: [file], isTest: true))
        }
        try registry.define("the option {word} is on") { world, context in
            let name = try text(context)
            guard let option = switches[name] else {
                throw StepFailure("There is no option \(name).")
            }
            world.options.complexity[keyPath: option] = true
        }
    }

    private static func defineMeasuring(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the file is measured") { world, _ in
            guard let file = world.files.first, world.files.count == 1 else {
                throw StepFailure("This step measures one file, and there are \(world.files.count).")
            }
            let result = SwiftCodeMetrics.functionMetrics(of: file, module: SpecWorld.module, options: world.options)
            world.functions = result.functions
            world.version = result.version
        }
        try registry.define("the module is measured") { world, _ in
            measure(world, platformTable: .bundled)
        }
        try registry.define("the module is measured without the table of platform names") { world, _ in
            measure(world, platformTable: PlatformTable(
                sdkVersion: "missing",
                types: [],
                protocols: [],
                freeFunctions: [],
                xcTest: [],
                xcTestFreeFunctions: []
            ))
        }
        try registry.define("the modules are measured together") { world, _ in
            let results = world.modules.map { SwiftCodeMetrics.analyzeModule($0, options: world.options) }
            world.package = SwiftCodeMetrics.analyzePackage(results)
        }
    }

    private static func defineVersions(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the result names the versions:") { world, context in
            try expectEqual(rows: versions(in: world), context.dataTable().rows, what: "The versions")
        }
        try registry.define("the result gives the {word} as {string}") { world, context in
            let row = context.arguments.map(\.text)
            let rows = try versions(in: world)
            try expect(rows.contains(row), "No version is \(row.joined(separator: " ")). There are: \(rows).")
        }
    }

    /// The name and the value of each version in the result.
    private static func versions(in world: SpecWorld) throws -> [[String]] {
        guard let version = world.version else {
            throw StepFailure("Nothing was measured. Add a When step.")
        }
        return [
            ["library", version.library],
            ["swiftSyntax", version.swiftSyntax],
            ["complexityDefinition", version.complexityDefinition],
            ["couplingDefinition", version.couplingDefinition ?? "-"],
            ["platformTable", version.platformTable ?? "-"],
            ["swiftLintReference", version.swiftLintReference]
        ]
    }

    private static func measure(_ world: SpecWorld, platformTable: PlatformTable) {
        let module = ModuleInput(name: SpecWorld.module, files: world.files, isTest: false)
        let result = SwiftCodeMetrics.analyzeModule(module, options: world.options, platformTable: platformTable)
        world.functions = result.functions
        world.version = result.version
        world.analysis = result
    }
}
