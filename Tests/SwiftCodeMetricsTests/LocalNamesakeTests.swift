//
//  LocalNamesakeTests.swift
//  SwiftCodeMetricsTests
//
//  Local types of one name in different scopes of a function are different
//  types, and a name reaches the one its position sees (Spec §2.2, §7.3,
//  issue 13).
//

import Foundation
import SwiftCodeMetrics
import SwiftParser
import Testing

@Suite("Local types of one name in one function (Spec §2.2)")
struct LocalNamesakeTests {
    private static let models = "struct Red {}\nstruct Blue {}\n"

    /// The paths of the types named like `Slot`, in order.
    private static func slots(_ analysis: ModuleAnalysis) -> [[String]] {
        analysis.types.map(\.key).filter { $0.localTo != nil }.map(\.path)
    }

    private static func edges(from path: [String], in analysis: ModuleAnalysis) -> [[String]] {
        analysis.typeEdges.filter { $0.source.path == path }.map(\.target.path)
    }

    @Test("types in sibling scopes are two, each with its own members and edges", arguments: [
        "if flag { A } else { B }",
        "do { A }; do { B }",
        "let one = { A }; let two = { B }",
        "switch flag { case true: A; case false: B }",
        "A; do { B }"
    ])
    func siblingScopes(body: String) {
        let source = body
            .replacingOccurrences(of: "A", with: "struct Slot { let red: Red? = nil; func run() {} }")
            .replacingOccurrences(of: "B", with: "struct Slot { let blue: Blue? = nil; func run() {} }")
        let analysis = Modules.analysis("App", [("A.swift", Self.models + "func pick(_ flag: Bool) { \(source) }")])

        #expect(Self.slots(analysis) == [["Slot"], ["Slot #2"]])
        #expect(Self.edges(from: ["Slot"], in: analysis) == [["Red"]])
        #expect(Self.edges(from: ["Slot #2"], in: analysis) == [["Blue"]])
        #expect(analysis.types.filter { $0.key.localTo != nil }.map(\.sizes.nom) == [1, 1])
    }

    @Test("variants of one type in the clauses of a #if stay one type")
    func conditionalVariants() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
        func pick() {
            #if DEBUG
            struct Slot { let one = 1 }
            #else
            struct Slot { let two = 2 }
            #endif
        }
        """)
        ])

        #expect(Self.slots(analysis) == [["Slot"]])
    }

    @Test("a type nested in one of them sits under it")
    func nestedTypes() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
        func pick() {
            do { struct Slot { struct Part { let one = 1 } } }
            do { struct Slot { struct Part { let two = 2 }; var part: Part? } }
        }
        """)
        ])

        #expect(Self.slots(analysis) == [["Slot"], ["Slot", "Part"], ["Slot #2"], ["Slot #2", "Part"]])
    }

    @Test("a name reaches the type of the innermost scope around it")
    func references() throws {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
        func pick(_ flag: Bool) {
            struct Slot {}
            func far(_ slot: Slot) {}
            if flag {
                struct Slot { func own() { let slot: Slot? = nil } }
                func near(_ slot: Slot) { let other: Slot? = nil }
            }
        }
        """)
        ])
        func targets(_ name: String) throws -> [[String]] {
            try #require(Modules.record(name, in: analysis)).typeReferences
                .filter { $0.spelling == "Slot" }.compactMap(\.target?.path)
        }

        #expect(try targets("far(_:)") == [["Slot"]])
        #expect(try targets("near(_:)") == [["Slot #2"], ["Slot #2"]])
        #expect(try targets("own()") == [["Slot #2"]])
    }

    @Test("declarations in a scope name that scope's type")
    func declarations() {
        let analysis = Modules.analysis("App", [
            ("A.swift", Self.models + """
        func pick() {
            do { class Base { let red: Red? = nil } }
            do {
                class Base { let blue: Blue? = nil }
                class Card: Base { typealias Parent = Base; var parent: Parent?; var other: Base? }
            }
        }
        """)
        ])
        let card = analysis.types.first { $0.key.path == ["Card"] }

        #expect(card?.superclass?.path == ["Base #2"])
        #expect(card?.declarationTypeReferences.compactMap(\.target?.path).allSatisfy { $0 == ["Base #2"] } == true)
    }

    @Test("outside its scope a name isn't the local type")
    func outOfScope() throws {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
        struct Slot {}
        func pick() { do { struct Slot {} }; func use(_ slot: Slot) {} }
        """)
        ])
        let use = try #require(Modules.record("use(_:)", in: analysis))

        #expect(use.typeReferences.compactMap(\.target).map(\.localTo) == [nil])
    }

    @Test("each previewed or closure type is its own, and a third one is #3")
    func otherScopes() {
        let previews = "#Preview { struct Slot {}; Slot() }\n#Preview { struct Slot {}; Slot() }"
        let closures = "let pair = ({ struct Slot {} }, { struct Slot {} }, { struct Slot {} })"

        #expect(Self.slots(Modules.analysis("App", [("A.swift", previews)])) == [["Slot"], ["Slot #2"]])
        #expect(Self.slots(Modules.analysis("App", [("A.swift", closures)])) == [["Slot"], ["Slot #2"], ["Slot #3"]])
    }

    @Test("equal types in sibling scopes have equal cohesion")
    func cohesion() {
        let slot = """
        struct Slot {
            var one = 1
            func a() -> Any { \\Slot.one }
            func b() -> Int { one }
        }
        """
        let analysis = Modules.analysis("App", [("A.swift", "func pick() { do { \(slot) }\ndo { \(slot) } }")])

        #expect(analysis.types.map(\.cohesion.lcom4) == [1, 1])
        #expect(analysis.types.map(\.cohesion.components.first?.members.count) == [2, 2])
    }

    @Test("a singleton is one in every scope", arguments: [
        "static let shared = Slot()",
        "static let shared: Slot = .init()",
        "class Part { static let shared = Slot.Part(); func use() { _ = Self.shared } }"
    ])
    func singletons(member: String) {
        let use = member.contains("func use") ? "" : "; func use() { _ = Self.shared }"
        let slot = "final class Slot { \(member)\(use) }"
        let analysis = Modules.analysis("App", [("A.swift", "func pick() { do { \(slot) }; do { \(slot) } }")])
        let users = analysis.functions.filter { $0.name == "use()" }

        #expect(users.map { $0.commonCoupling?.singletons.count } == [1, 1])
    }

    @Test("a name reaches its own file's type when functions of two files have one key")
    func sameKeyInTwoFiles() {
        let body = "func pick() { struct Slot {}; func use(_ slot: Slot) {} }"
        let analysis = Modules.analysis("App", [
            ("A.swift", body),
            ("B.swift", "// Moves the scope below past the first file's.\n" + body)
        ])
        let users = analysis.functions.filter { $0.name == "use(_:)" }

        #expect(users.map { $0.typeReferences.compactMap(\.target?.path) } == [[["Slot"]], [["Slot"]]])
    }

    @Test("a superclass is found from the file that names it")
    func superclassInSecondFile() {
        let analysis = Modules.analysis("App", [
            ("Client+Apple.swift", "extension Client { func open() { class Handler {} } }"),
            ("Client+Linux.swift", """
            // Moves the scope below past the first file's, which is another
            // platform's variant that the manifest leaves out.
            extension Client { func open() { class Base { var state = 1 }; class Handler: Base {} } }
            """)
        ])
        let handler = analysis.types.first { $0.key.path == ["Handler"] }

        #expect(handler?.superclass?.path == ["Base"])
    }

    @Test("a stored file pass gives the same result as a fresh one")
    func caching() throws {
        let slot = "class Base {}; class Slot: Base { static let shared = Slot(); var other: Slot? }"
        let tree = Parser.parse(source: "func pick() { do { \(slot) }; do { \(slot) } }")
        let input = ModuleInput(name: "App", files: [SourceFileInput(path: "A.swift", tree: tree)], isTest: false)
        let pass = SwiftCodeMetrics.analyzeFile(input.files[0], module: "App")
        let stored = try JSONDecoder().decode(FileAnalysis.self, from: JSONEncoder().encode(pass))

        #expect(SwiftCodeMetrics.analyzeModule(name: "App", isTest: false, files: [stored])
            == SwiftCodeMetrics.analyzeModule(input))
    }
}
