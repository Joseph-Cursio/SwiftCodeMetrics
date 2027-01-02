//
//  MetricsSteps+Types.swift
//  SwiftCodeMetricsSpecs
//
//  Steps about types: their sizes, and the groups their members fall into.
//

import Gherkin
import SwiftCodeMetrics

extension MetricsSteps {
    typealias Types = Columns<TypeResult>
    typealias Groups = Columns<CohesionComponent>

    /// The columns of a table of types.
    static let typeColumns = Types(cells: [
        "type": { path($0.key) },
        "kind": { String(describing: $0.kind) },
        "members": { Types.text($0.sizes.nom) },
        "instance": { Types.text($0.sizes.instanceMembers) },
        "static": { Types.text($0.sizes.staticMembers) },
        "stored properties": { Types.text($0.sizes.noa) },
        "cases": { Types.text($0.sizes.caseCount) },
        "conforms to": { Types.text($0.conformances.map(\.name)) },
        "cognitive": { Types.text($0.wmc.cognitive) },
        "decisions": { Types.text($0.wmc.decisions) },
        "requirements": { Types.text($0.protocolFacts?.requirementCount) },
        "groups": { Types.text($0.cohesion.lcom4) },
        "why not": { $0.cohesion.nullReason.map(String.init(describing:)) ?? Types.nothing },
        "uses": { Types.text($0.coupling.ceTotal) },
        "used by": { Types.text($0.coupling.caWithinModule) },
        "platform names": { Types.text($0.coupling.platformNameCount) },
        "external names": { Types.text($0.coupling.externalNameCount) }
    ])

    /// The columns of a table of groups of members.
    static let groupColumns = Groups(cells: [
        "members": { Groups.text($0.members.map(member)) },
        "stored properties": { Groups.text($0.attributes) }
    ])

    /// A member's declaration, without the type it is in.
    private static func member(_ key: MemberKey) -> String {
        key.text.components(separatedBy: "::").last ?? key.text
    }

    static func defineTypes(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the types are:") { world, context in
            try typeColumns.check(world.measuredModule().types, against: context.dataTable(), what: "The types")
        }
        try registry.define("the groups in {string} are:") { world, context in
            let type = try world.type(text(context))
            try groupColumns.check(
                type.cohesion.components,
                against: context.dataTable(),
                what: "The groups in \(path(type.key))"
            )
        }
        try registry.define("the members of {string} in no group are:") { world, context in
            let cohesion = try world.type(text(context)).cohesion
            let rows = cohesion.isolatedMembers.map { [member($0), "uses no stored property"] }
                + cohesion.excludedMembers.map { [member($0.key), String(describing: $0.reason)] }
            try expectEqual(
                rows: rows,
                Array(context.dataTable().rows.dropFirst()),
                what: "The members in no group",
                header: ["member", "why"]
            )
        }
    }
}
