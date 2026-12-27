//
//  Trait+Corpus.swift
//  SwiftCodeMetricsTests
//
//  Skips a test whose corpus isn't on this machine.
//

import Testing

extension Trait where Self == ConditionTrait {
    /// Skips the test, and says why, unless this machine has `corpus`.
    static func needs(_ corpus: Corpus) -> Self {
        .enabled(if: corpus.isAvailable, "needs \(corpus.testDescription)")
    }
}
