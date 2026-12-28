//
//  ModuleNamesakeTests.swift
//  SwiftCodeMetricsTests
//
//  A declaration named like a module hides the module where it is in sight
//  (Spec §7.3 step 1).
//

import Foundation
import SwiftCodeMetrics
import Testing

@Suite("Declarations named like a module (Spec §7.3)")
struct ModuleNamesakeTests {
    /// A program and whether its `App.Item` reaches a type.
    struct Combination {
        let source: String
        let isReached: Bool
    }

    /// The programs in `shadowed` whose `App` is a member of a type.
    static let memberPrograms: Set = [0, 4]

    /// Programs in module App that declare another `App`, first in a type.
    static let shadowed = [
        "struct Shop { struct App { struct Item { var name = 1 } }; func run() { USE } }",
        "struct Shop { func run() { struct App { struct Item { var name = 1 } }; USE } }",
        "struct Near { struct Item { var name = 1 } }; typealias App = Near; struct Shop { func run() { USE } }",
        "struct Near { struct Item { var name = 1 } }; struct Shop { func run() { typealias App = Near; USE } }",
        "struct Near { struct Item { var name = 1 } }; struct Shop { typealias App = Near; func run() { USE } }",
        "protocol Has { associatedtype Item }; struct Shop { func run<App: Has>(_ app: App.Type) { USE } }"
    ]

    /// `App.Item` in a key path, a type and an expression.
    static let uses = [#"_ = \App.Item.name"#, "let one: App.Item? = nil", "_ = App.Item(name: 1)"]

    /// Every program with every use, but a member `App` only with a key path:
    /// elsewhere it doesn't hide the module yet.
    static let combinations = shadowed.enumerated().flatMap { index, program in
        uses.enumerated().compactMap { use, text in
            memberPrograms.contains(index) && use > 0 ? nil : Combination(
                source: "struct Item { var top = 1 }\n" + program.replacingOccurrences(of: "USE", with: text),
                // A generic parameter reaches nothing, and a local name in an
                // expression counts for nothing (Spec §7.2).
                isReached: index < shadowed.count - 1 && use < uses.count - 1
            )
        }
    }

    @Test("a declaration named like the module hides it", arguments: combinations)
    func moduleNames(combination: Combination) {
        let analysis = Modules.analysis("App", [("A.swift", combination.source)])

        #expect(analysis.functions.isEmpty == false)
        #expect(analysis.functions.flatMap(\.typeReferences).allSatisfy { $0.target?.path != ["Item"] })
        #expect(analysis.typeEdges.allSatisfy { $0.target.path != ["Item"] })
    }

    @Test("the declaration's own nested type is reached", arguments: combinations.filter(\.isReached))
    func reached(combination: Combination) {
        let analysis = Modules.analysis("App", [("A.swift", combination.source)])
        let references = Modules.record("run()", in: analysis)?.typeReferences ?? []
        let paths = references.compactMap(\.target?.path)

        // Not the top-level `Item`, but one nested in `Near` or an `App`.
        #expect(paths.contains { $0.count > 1 && $0.last == "Item" })
    }

    @Test("without one, the name is the module", arguments: uses)
    func modules(use: String) {
        let source = "struct Item { var name = 1 }\nstruct Shop { struct Item {}; func run() { \(use) } }"
        let analysis = Modules.analysis("App", [("A.swift", source)])

        #expect(analysis.typeEdges.map(\.target.path) == [["Item"]])
    }

    @Test("an extension of a nested type doesn't see its outer type's members", arguments: [
        "extension Out.Slot { func run(_ item: App.Item) {} }",
        "extension Out.Slot { func run() { _ = App.Item(top: 1) } }",
        "extension Out.Slot { func run() { typealias It = App.Item; let one: It? = nil } }"
    ])
    func extensions(source: String) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Item { var top = 1 }
            struct Out { struct App { struct Item { var name = 1 } }; struct Slot {} }
            \(source)
            """)
        ])

        #expect(analysis.typeEdges.map(\.target.path) == [["Item"]])
    }

    @Test("a type's where clause doesn't see its members")
    func whereClauses() {
        let analysis = Modules.analysis("App", [
            ("A.swift", "protocol Proto {}\nstruct Shop<Key> where Key: App.Proto { enum App { case one } }")
        ])

        #expect(analysis.typeEdges.map(\.target.path) == [["Proto"]])
    }

    @Test("a selector reaches past a nearer type")
    func selectors() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Shop { struct Item { var name = 1 } }
            struct Host {
                struct Shop { struct Item {} }
                func run() { _ = \\App::Shop.Item.name }
            }
            """)
        ])

        #expect(analysis.typeEdges.map(\.target.path) == [["Shop", "Item"]])
    }

    @Test("a platform module's name is hidden too")
    func platformModules() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            import Foundation
            struct Shop {
                func own() { struct Foundation { struct URL {} }; let one: Foundation.URL? = nil }
            }
            struct Other { func other() { let one: Foundation.URL? = nil } }
            """)
        ])
        let spelled = { (name: String) in
            Modules.record(name, in: analysis)?.typeReferences.first { $0.spelling == "Foundation.URL" }
        }

        #expect(spelled("own()")?.target?.path == ["Foundation", "URL"])
        #expect(spelled("other()")?.bucket == .platform)
    }
}
