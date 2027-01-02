//
//  MetricsSteps+Modules.swift
//  SwiftCodeMetricsSpecs
//
//  Steps about the modules of a package.
//

import Gherkin
import SwiftCodeMetrics

extension MetricsSteps {
    typealias Modules = Columns<ModuleCoupling>

    /// The columns of a table of modules.
    static let moduleColumns = Modules(cells: [
        "module": \.module,
        "imports": { Modules.text($0.ceAll) },
        "of the package": { Modules.text($0.cePackage) },
        "with re-exports": { Modules.text($0.ceWithReexports) },
        "imported by": { Modules.text($0.caDirect) },
        "or through a re-export": { Modules.text($0.caWithReexports) },
        "by tests": { Modules.text($0.caTests) },
        "instability": { $0.instability.map { String($0) } ?? Modules.nothing }
    ])

    static func defineModules(in registry: inout StepRegistry<SpecWorld>) throws {
        try registry.define("the modules are:") { world, context in
            guard let package = world.package else {
                throw StepFailure("The modules weren't measured together.")
            }
            try moduleColumns.check(package.modules, against: context.dataTable(), what: "The modules")
        }
    }
}
