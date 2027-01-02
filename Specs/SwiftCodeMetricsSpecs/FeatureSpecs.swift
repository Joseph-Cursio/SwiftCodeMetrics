//
//  FeatureSpecs.swift
//  SwiftCodeMetricsSpecs
//
//  Runs Specs/Features, a test case for each scenario.
//

import Gherkin
import GherkinTesting
import Testing

@Suite("Features (Specs/Features)")
struct FeatureSpecs {
    @Test("every feature file parses, so that none is left out of the run")
    func parsing() {
        FeatureFiles.shared.recordErrors()
    }

    @Test(arguments: FeatureFiles.shared.scenarios)
    func scenario(_ scenario: FeatureScenario) async throws {
        let runner = ScenarioRunner(registry: try MetricsSteps.registry()) { SpecWorld() }
        scenario.record(
            await runner.run(scenario.pickle),
            addStepsTo: "Specs/SwiftCodeMetricsSpecs/MetricsSteps.swift"
        )
    }
}
