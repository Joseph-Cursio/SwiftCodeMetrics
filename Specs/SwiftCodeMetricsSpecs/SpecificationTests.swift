//
//  SpecificationTests.swift
//  SwiftCodeMetricsSpecs
//
//  The features say what Docs/Spec.md says: the same worked examples with the
//  same scores. ConstructTableTests compares the construct table.
//

import Foundation
import Gherkin
import GherkinTesting
import Testing

@Suite("The features and the specification (Docs/Spec.md)")
struct SpecificationTests {
    static func specification() throws -> String {
        let file = FeatureFiles.specs.deletingLastPathComponent().appendingPathComponent("Docs/Spec.md")
        return try String(contentsOf: file, encoding: .utf8)
    }

    /// The text from the line that starts with `heading` to the next heading of any level.
    static func section(_ heading: String, of text: String) throws -> String {
        let start = try #require(text.range(of: "\n\(heading) "), "Docs/Spec.md has no section \(heading)")
        let rest = text[start.upperBound...]
        return String(rest[..<(rest.range(of: "\n#")?.lowerBound ?? rest.endIndex)])
    }

    /// The scenarios of `feature` whose name `isWanted` accepts.
    static func scenarios(_ feature: String, where isWanted: (String) -> Bool) -> [Pickle] {
        FeatureFiles.shared.scenarios.map(\.pickle).filter { $0.uri.hasSuffix(feature) && isWanted($0.name) }
    }

    @Test("each worked example has the code and the scores that section 6 gives", arguments: 1...18)
    func workedExample(_ number: Int) throws {
        let text = try Self.section("### 6.\(number)", of: Self.specification())
        let found = Self.scenarios("worked_examples.feature") { $0.hasSuffix("(example 6.\(number))") }
        let pickle = try #require(found.first, "No scenario is called (example 6.\(number))")
        let code = try #require(pickle.steps.compactMap(\.docString).first?.content)
        let table = try #require(pickle.steps.compactMap(\.dataTable).first)

        let codeBlock = try #require(text.firstMatch(of: #/```swift\n(?<code>(?s:.*?))\n```/#))
        #expect(code == String(codeBlock.code))

        // `- **C = 6.**`, for every function of the example, or a row `| render(_:) | 0 (why) | 0 | 0 |` for each.
        let stated = text.matches(of: #/\n- \*\*(?:C|D|SL) = (?<score>\d+)/#).map { String($0.score) }
        let rows = text.matches(of: #/\n\| `(?<name>[^`]+)` \| (?<c>\d+)[^|]*\| (?<d>\d+)[^|]*\| (?<sl>\d+)/#)
            .map { [$0.name, $0.c, $0.d, $0.sl].map(String.init) }
        let expected = rows.isEmpty ? try table.rows.dropFirst().map { [try #require($0.first)] + stated } : rows
        #expect(Array(table.rows.dropFirst()) == expected)
    }
}
