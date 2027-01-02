//
//  OpenScenarioTests.swift
//  SwiftCodeMetricsSpecs
//
//  Every @wip and @undecided scenario has the link of its issue above it.
//

import Foundation
import GherkinTesting
import Testing

@Suite("Scenarios that are unfinished or undecided")
struct OpenScenarioTests {
    /// The lines with a `@wip` or `@undecided` tag and no issue link above it.
    private static func tagsWithoutLink(in text: String) -> [Int] {
        // The tags and comments since the last line that is neither.
        var above: [String] = []
        // What closes the doc string being read. A tag inside one belongs to the example, not to the file.
        var docStringEnd: String?
        var found: [Int] = []
        for (index, rawLine) in text.components(separatedBy: "\n").enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if let end = docStringEnd {
                docStringEnd = line == end ? nil : end
                continue
            }
            docStringEnd = ["\"\"\"", "```"].first { line.hasPrefix($0) }
            guard line.hasPrefix("#") || line.hasPrefix("@") else {
                above = []
                continue
            }
            above.append(line)
            let tags = line.hasPrefix("@") ? line.components(separatedBy: " ") : []
            let isOpen = tags.contains("@wip") || tags.contains("@undecided")
            if isOpen, !above.contains(where: { $0.contains("/issues/") }) {
                found.append(index + 1)
            }
        }
        return found
    }

    @Test("each links to its issue")
    func issueLinks() throws {
        let features = FeatureFiles.specs.appendingPathComponent("Features")
        let files = try FileManager.default.subpathsOfDirectory(atPath: features.path)
            .filter { $0.hasSuffix(".feature") }
        #expect(!files.isEmpty, "No features found in \(features.path)")

        for file in files {
            let text = try String(contentsOf: features.appendingPathComponent(file), encoding: .utf8)
            for line in Self.tagsWithoutLink(in: text) {
                Issue.record("\(file):\(line) has no issue link above its tag")
            }
        }
    }
}
