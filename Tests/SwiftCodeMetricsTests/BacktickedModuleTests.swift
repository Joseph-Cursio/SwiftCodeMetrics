//
//  BacktickedModuleTests.swift
//  SwiftCodeMetricsTests
//
//  Backticks around a module's name change nothing: `` `Lib`::Item `` is
//  `Lib::Item` (Spec §7.3 step 1).
//

import SwiftCodeMetrics
import Testing

@Suite("Module names in backticks (Spec §7.3)")
struct BacktickedModuleTests {
    /// What a module gives, without the texts that keep backticks.
    struct Digest: Equatable {
        let references: [[TypeReference]]
        let edges: [[TypeKey]]
        let types: [TypeKey]
        let calls: [[String]]
        let shared: [CommonCoupling?]
        let lcom4: [Int?]
        let conformances: [[TypeKey?]]

        init(_ source: String) {
            let analysis = Modules.analysis("App", [("A.swift", source)])
            let written = analysis.functions.map(\.typeReferences) + analysis.types.map(\.declarationTypeReferences)
            references = written.map { list in
                list.map { reference in
                    // Backticks move what follows them.
                    var copy = reference
                    copy.utf8Offset = 0
                    return copy
                }
            }
            edges = analysis.typeEdges.map { [$0.source, $0.target] }
            types = analysis.types.map(\.key)
            calls = analysis.functions.map { Modules.headline($0) }
            shared = analysis.functions.map(\.commonCoupling)
            lcom4 = analysis.types.map(\.cohesion.lcom4)
            conformances = analysis.types.map { $0.conformances.map(\.target) }
        }
    }

    private static let declarations = """
    import Foundation
    import Lib
    protocol Tagged {}
    class Base { var size = 1; func grow() { size += 1 } }
    struct Item { var top = 1; static let shared = Item(); static func make() -> Item { Item() }; struct Part {} }
    var counter = 0
    func go() {}
    func Big() {}
    typealias Other = Item

    """

    /// Uses of a module's name, with `´` for the backticks.
    static let programs = [
        // This module, an imported one and a platform one, in types.
        "struct Host { var one: ´App´::Item }",
        "struct Host { var one: ´Lib´::Item }",
        "struct Host { var one: ´Foundation´::URL; var two: ´Swift´::Int }",
        "struct Host { func run(_ one: ´App´::Item.Part) {} }",
        "struct Host { struct Item {}; func run() { let one: ´App´::Item? = nil; _ = one } }",
        "typealias Another = ´App´::Item; struct Host { var one: Another }",
        "struct Host: ´App´::Tagged {}",
        "class Host: ´App´::Base { func run() -> Int { size } }",
        "extension ´App´::Item { func run() -> Int { top } }",
        "extension ´Lib´::Item { func run() {} }",
        "extension ´Swift´::String { func run() {} }",
        "struct Host { @´Lib´::Wrap var one = 1 }",
        // In expressions.
        "struct Host { func run() { _ = ´App´::Item() } }",
        "struct Host { func run() { _ = ´App´::Item.make(); _ = ´App´::Item.shared } }",
        "struct Host { func run() { _ = ´App´::Other.make(); ´App´::Big() } }",
        "struct Host { func run() { _ = ´App´::Item.Part.self } }",
        "struct Host { func run() { _ = [´App´::Item].self; _ = ´Lib´::Item() } }",
        "struct Host { func go() {}; func run() { ´App´::go(); ´Lib´::go(); ´App´::counter += 1 } }",
        "struct Host { func run() -> Any { \\´App´::Item.top } }",
        // With a dot.
        "struct Host { var one: ´App´.Item; func run() { _ = ´App´.Item.make(); ´App´.go() } }"
    ]

    @Test("a program with them gives the same as without", arguments: programs)
    func same(program: String) {
        let plain = Self.declarations + program.replacing("´", with: "")
        let written = Self.declarations + program.replacing("´", with: "`")

        #expect(Digest(written) == Digest(plain))
    }

    @Test("the type is this module's")
    func ownModule() {
        let analysis = Modules.analysis("App", [
            ("A.swift", "struct Item {}\nstruct Host { var one: `App`::Item }")
        ])

        #expect(Modules.targets(of: Modules.type("Host", in: analysis), in: analysis) == ["Item"])
    }

    @Test("a view is a view", arguments: [
        "SwiftUI::View", "`SwiftUI`::View", "`SwiftUI`.View", "SwiftUI.`View`", "`SwiftUI`::`View`", "`View`"
    ])
    func views(name: String) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            import SwiftUI
            struct Card: \(name) { var body: some View { Text("a") } }
            struct User { var card: Card }
            """)
        ])

        #expect(analysis.typeEdges.map(\.targetClass) == [.view])
    }

    @Test("a name with a dot in it is no qualified name")
    func rawNames() {
        let analysis = Modules.analysis("App", [
            ("A.swift", "import Lib\nstruct Card: `SwiftUI.View` {}\nstruct User { var card: Card }")
        ])

        #expect(analysis.typeEdges.map(\.targetClass) == [.concrete])
    }

    @Test("an import in backticks names the module too")
    func imports() {
        let analysis = Modules.analysis("App", [
            ("A.swift", "import `Lib`\nstruct Item {}\nstruct Host { var one: Lib.Item }")
        ])

        #expect(analysis.imports.map(\.module) == ["Lib"])
        #expect(analysis.typeEdges.isEmpty)
    }
}
