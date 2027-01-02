//
//  FeatureFiles+Shared.swift
//  SwiftCodeMetricsSpecs
//
//  Where the features are.
//

import Foundation
import GherkinTesting

extension FeatureFiles {
    /// Specs, the folder around this target's.
    static let specs = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    /// Specs/Features.
    static let shared = FeatureFiles(directory: specs.appendingPathComponent("Features"))
}
