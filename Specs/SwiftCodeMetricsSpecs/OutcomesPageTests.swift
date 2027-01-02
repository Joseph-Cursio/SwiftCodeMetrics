//
//  OutcomesPageTests.swift
//  SwiftCodeMetricsSpecs
//
//  Specs/OUTCOMES.md lists every feature, and links to none that isn't there.
//

import Foundation
import GherkinTesting
import Testing

@Suite("The outcomes page (Specs/OUTCOMES.md)")
struct OutcomesPageTests {
    @Test("the page links to every feature, and every feature it links to is there")
    func features() throws {
        let specs = FeatureFiles.specs
        let page = try String(contentsOf: specs.appendingPathComponent("OUTCOMES.md"), encoding: .utf8)
        let targets = page.components(separatedBy: "](").dropFirst().map { $0.prefix { !")#".contains($0) } }
        let links = Set(targets.map(String.init).filter { $0.hasPrefix("Features/") })
        let files = try FileManager.default.subpathsOfDirectory(atPath: specs.path)
            .filter { $0.hasPrefix("Features/") && $0.hasSuffix(".feature") }
        #expect(!files.isEmpty, "No features found in \(specs.path)")

        for file in files {
            #expect(links.contains { file == $0 || file.hasPrefix($0 + "/") }, "The page doesn't list \(file)")
        }
        for link in links {
            let isThere = files.contains { $0 == link || $0.hasPrefix(link + "/") }
            #expect(isThere, "The page links to \(link), which isn't there")
        }
    }
}
