//
//  SpecWorld.swift
//  SwiftCodeMetricsSpecs
//
//  What one scenario builds up: the code it gives, and what the library
//  said about it.
//

import Gherkin
import SwiftCodeMetrics
import SwiftParser

/// The state of one scenario.
final class SpecWorld {
    /// The name of the module that the scenario's files are in, unless it names modules itself.
    static let module = "App"

    /// The code of the files, in the order they were given.
    var files: [SourceFileInput] = []
    /// The modules given by name, in the order they were given.
    var modules: [ModuleInput] = []
    /// The options to measure with.
    var options = MetricsOptions()
    /// A piece of code with a place for other code in it.
    var construct: String?

    /// The records of the functions.
    var functions: [FunctionRecord] = []
    /// The versions in the result, once something was measured.
    var version: MetricsVersion?
    /// The result for a module.
    var analysis: ModuleAnalysis?
    /// The result for several modules.
    var package: PackageAnalysis?

    /// Parses `source`, and throws unless it has a mistake exactly when `hasMistake` says so. The parser itself would
    /// repair one without a word.
    static func file(_ path: String, _ source: String, hasMistake: Bool) throws -> SourceFileInput {
        let tree = Parser.parse(source: source)
        let found = tree.hasError ? "a mistake" : "no mistake"
        try expect(tree.hasError == hasMistake, "\(path) has \(found) in it, and the step says otherwise.")
        return SourceFileInput(path: path, tree: tree)
    }

    /// The functions, or a failure when nothing was measured.
    func measuredFunctions() throws -> [FunctionRecord] {
        try expect(version != nil, "Nothing was measured. Add a When step.")
        return functions
    }

    /// The one function called `name`.
    func function(_ name: String) throws -> FunctionRecord {
        let matches = try measuredFunctions().filter { $0.name == name }
        guard let match = matches.first, matches.count == 1 else {
            let names = try measuredFunctions().map(\.name).joined(separator: ", ")
            throw StepFailure("\(matches.count) functions are called \(name). There are: \(names).")
        }
        return match
    }

    /// The result for the module, or a failure when none was measured.
    func measuredModule() throws -> ModuleAnalysis {
        guard let analysis else {
            throw StepFailure("No module was measured. Use the step that measures one.")
        }
        return analysis
    }

    /// The one type called `name`.
    func type(_ name: String) throws -> TypeResult {
        let types = try measuredModule().types
        guard let match = types.first(where: { $0.key.path.joined(separator: ".") == name }) else {
            let names = types.map { $0.key.path.joined(separator: ".") }.joined(separator: ", ")
            throw StepFailure("No type is called \(name). There are: \(names).")
        }
        return match
    }

    deinit {
        // Nothing to release.
    }
}
