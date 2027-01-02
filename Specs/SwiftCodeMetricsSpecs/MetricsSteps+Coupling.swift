//
//  MetricsSteps+Coupling.swift
//  SwiftCodeMetricsSpecs
//
//  Steps about what a function or a type uses.
//

import Gherkin
import SwiftCodeMetrics

extension MetricsSteps {
    typealias Calls = Columns<CallKeyItem>
    typealias Names = Columns<TypeReference>
    typealias Edges = Columns<TypeCoupling>

    /// The columns of a table of calls.
    static let callColumns = Calls(cells: [
        "call": \.key,
        "kind": { String(describing: $0.receiver) },
        "places": { Calls.text($0.siteCount) }
    ])

    /// The columns of a table of type names.
    static let nameColumns = Names(cells: [
        "name": \.spelling,
        "named in": { String(describing: $0.edgeKind) },
        "belongs to": { $0.bucket.map(String.init(describing:)) ?? Names.nothing }
    ])

    /// The columns of a table of edges between types.
    static let edgeColumns = Edges(cells: [
        "from": { path($0.source) },
        "to": { path($0.target) },
        "which is": { $0.targetClass.map(String.init(describing:)) ?? Edges.nothing },
        "named in": { Edges.text($0.kinds.map(String.init(describing:)).sorted()) }
    ])

    /// A type's name, with the types it is nested in.
    static func path(_ key: TypeKey) -> String {
        key.path.joined(separator: ".")
    }

    static func defineCoupling(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("{string} calls:") { world, context in
            let function = try world.function(text(context))
            guard let fanOut = function.fanOut else {
                throw StepFailure("\(function.name) has no fan-out: its coupling is \(function.couplingStatus).")
            }
            try callColumns.check(fanOut.calls, against: context.dataTable(), what: "The calls of \(function.name)")
        }
        try registry.define("{string} names the types:") { world, context in
            let function = try world.function(text(context))
            try nameColumns.check(
                function.typeReferences,
                against: context.dataTable(),
                what: "The type names in \(function.name)"
            )
        }
        try registry.define("the types use each other as follows:") { world, context in
            try edgeColumns.check(
                world.measuredModule().typeEdges,
                against: context.dataTable(),
                what: "The edges between types"
            )
        }
        try registry.define("the circles of types are:") { world, context in
            let circles = try world.measuredModule().typeCycles.map { [$0.map(path).sorted().joined(separator: ", ")] }
            try expectEqual(rows: circles, context.dataTable().rows, what: "The circles")
        }
        try registry.define("there is no circle of types") { world, _ in
            let circles = try world.measuredModule().typeCycles.map { $0.map(path) }
            try expect(circles.isEmpty, "There are circles: \(circles).")
        }
    }
}
