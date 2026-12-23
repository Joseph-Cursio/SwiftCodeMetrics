//
//  TypeSugarTests.swift
//  SwiftCodeMetricsTests
//
//  Type names written inside sugar in an expression: `[Release].self`,
//  `[Release]()`, `Release?.self` (Spec §7.3), and the values that look
//  like them.
//

import SwiftCodeMetrics
import SwiftOperators
import SwiftParser
import SwiftSyntax
import Testing

@Suite("Type names inside sugar in expressions (Spec §7.3)")
struct TypeSugarTests {
    /// Declarations every case can name.
    private static let declarations = """
    struct Release: Hashable { static let all: [Release] = [] }
    struct Draft {}
    struct Box<Item> { struct Entry {} }
    protocol Named {}
    protocol Dated {}
    typealias Both = Named & Dated
    enum Flag { static let ON = 1 }
    let LIMIT = 3
    """

    /// `key`'s path, dotted.
    private static func path(_ key: TypeKey) -> String {
        key.path.joined(separator: ".")
    }

    /// The module types `expression`, the body of a method of `Check`, makes
    /// `Check` depend on.
    private func targets(of expression: String) -> Set<String> {
        Set(analysis(of: expression).typeEdges.filter { $0.source.path == ["Check"] }.map { Self.path($0.target) })
    }

    /// The analysis of the declarations and `Check`, whose method's body is
    /// `expression`.
    private func analysis(of expression: String) -> ModuleAnalysis {
        Modules.analysis("Kit", [
            ("A.swift", Self.declarations),
            ("Check.swift", "struct Check { func run(_ value: Int) -> Any { \(expression) } }")
        ])
    }

    @Test("a type in sugar before a member or a call is a type reference", arguments: [
        "[Release].self", "[Release]()", "[Release](repeating: value, count: 1)", "[Release].init()",
        "[Release?].self", "Release?.self", "Release?.none as Any", "[Release]?.none as Any",
        "[[Release]].self", "[[Release]]()", "[String: Release].self", "[Release: Int]()",
        "[String: [Release]]()", "[_: Release]()", "(Release, Int).self", "[(name: Release, Int)]()",
        "([Release]).self", "[(Release) -> Void]()", "[() -> Release]()", "((Int) async throws -> Release).self",
        "[(Release...) -> Void]()", "[Kit::Release].self", "[Release].Index.self", "[Release].load()",
        "Release?.load()", "[Release].self is Any.Type", "value > 0 ? [Release].self : [Int].self",
        "[pid_t: Release]()", "(pid_t, Release).self", "[(Release) -> pid_t]()", "[size_t: [Release]].init()",
        "(Release, repeat each Rest).self", "(repeat (Release, each Rest)).self", "Release?.Type.self"
    ])
    func sugaredType(_ expression: String) {
        #expect(targets(of: expression) == ["Release"])
    }

    @Test("every type of the sugar is a reference")
    func severalTypes() {
        #expect(targets(of: "[Release: Draft]()") == ["Release", "Draft"])
        #expect(targets(of: "((Release, Draft) -> Named).self") == ["Release", "Draft", "Named"])
        #expect(targets(of: "[Named & Dated].self") == ["Named", "Dated"])
        #expect(targets(of: "[Both].self") == ["Named", "Dated"])
        #expect(targets(of: "[Box<Int>.Entry]()") == ["Box.Entry"])
        #expect(targets(of: "[Box<Release>].self") == ["Box", "Release"])
        #expect(targets(of: "[any Named: Release]()") == ["Named", "Release"])
        #expect(targets(of: "[kit.Thing: Release].load()") == ["Release"])
    }

    @Test("folded operators read alike")
    func foldedOperators() throws {
        let source = Self.declarations + "\nstruct Check { func run() -> Any { [(Release) -> Draft]() } }"
        let tree = OperatorTable.standardOperators.foldAll(Parser.parse(source: source)) { _ in
            // An operator the table lacks leaves its sequence unfolded.
        }
        let file = try #require(tree.as(SourceFileSyntax.self))
        let files = [SourceFileInput(path: "A.swift", tree: file)]
        let analysis = SwiftCodeMetrics.analyzeModule(ModuleInput(name: "Kit", files: files, isTest: false))
        let edges = analysis.typeEdges.filter { $0.source.path == ["Check"] }
        #expect(Set(edges.map { Self.path($0.target) }) == ["Release", "Draft"])
    }

    @Test("a value in brackets is no type reference", arguments: [
        "[EPERM, EACCES].contains(value)", "[EPERM].contains(value)", "(EPERM, EACCES).0", "[EPERM: 1].count",
        "[EPERM]", "[(EPERM, 1)].count", "(EPERM...EACCES).contains(value)", "NSApp?.activate() as Any",
        "[LIMIT].contains(value)", "[Flag.ON, LIMIT].count", "(value & S_IFMT).description", "[LIMIT].self",
        "[value: EPERM].count", "(value, EPERM).URL", "SHARED?.URL as Any", "[EPERM].none"
    ])
    func value(_ expression: String) throws {
        let analysis = analysis(of: expression)
        let check = try #require(analysis.functions.first { $0.name.hasPrefix("run") })
        let names = Set(check.typeReferences.map(\.spelling)).subtracting(["Int", "Any", "Flag"])
        #expect(names.isEmpty)
    }

    @Test("a type no module file declares counts when only a type can stand there", arguments: [
        "[Ledger].self", "[Ledger]()", "[Ledger].init()", "[Ledger].Index.self", "[pid_t: Ledger]()",
        "[pid_t: Ledger].init()", "Ledger?.none as Any", "Ledger?.some(value) as Any"
    ])
    func undeclaredType(_ expression: String) throws {
        let analysis = analysis(of: expression)
        let check = try #require(analysis.functions.first { $0.name.hasPrefix("run") })
        #expect(check.typeReferences.contains { $0.spelling == "Ledger" })
    }

    @Test("a declared name is a value where no type can be written", arguments: [
        "[Release, Draft].count", "[Release: Draft, Draft: Release].count", "[Release: 1].count", "[1: Release].count",
        "(Release | Draft).rawValue", "(Release...Draft).count", "(Release--).count", "[Release(all:)].count",
        "[Release]", "[value: Release].count", "[box<Int>: Release].count",
        "[make().Thing: Release].count"
    ])
    func declaredValue(_ expression: String) {
        #expect(targets(of: expression).isEmpty)
    }

    @Test("a type in brackets is no member use")
    func cohesion() throws {
        let analysis = Modules.analysis("Kit", [
            ("A.swift", """
            struct Release {}
            struct Check {
                var count = 0
                func first() -> Any { [Release].self }
                func third() -> Any { [Release].load() }
                func second() -> Int { count }
            }
            """)
        ])
        let check = try #require(Modules.type("Check", in: analysis))
        #expect(check.cohesion.isolatedMembers.map(Modules.memberName) == [
            "func first() -> Any", "func third() -> Any"
        ])
        #expect(check.cohesion.unresolvedMemberRefs.isEmpty)
        #expect(check.coupling.ceTotal == 1)
    }

    @Test("a global named like a platform type is still a global in brackets", arguments: [
        "[URL].contains(3)", "[URL, 1].contains(3)", "(URL).description", "UUID?.description as Any"
    ])
    func globals(_ expression: String) throws {
        let analysis = Modules.analysis("Kit", [
            ("A.swift", "let URL = 3\nlet UUID: Int? = 4"),
            ("Check.swift", "import Foundation\nstruct Check { func run() -> Any { \(expression) } }")
        ])
        let check = try #require(analysis.functions.first { $0.name.hasPrefix("run") })
        #expect(check.commonCoupling?.globalRefs == 1)
    }

    @Test("an inherited constant in brackets is still a member use", arguments: [
        "[LIMITB].contains(2)", "[LIMITB, 2].contains(2)", "LIMITB?.description as Any"
    ])
    func inheritedConstants(_ expression: String) throws {
        let analysis = Modules.analysis("Kit", [
            ("A.swift", "import Lib\nclass Check: LibBase { func run() -> Any { \(expression) } }")
        ])
        let check = try #require(Modules.type("Check", in: analysis))
        #expect(check.cohesion.unresolvedMemberRefs == ["LIMITB"])
    }

    @Test("stored properties and default arguments count too")
    func otherPlaces() {
        let analysis = Modules.analysis("Kit", [
            ("A.swift", """
            struct Release {}
            struct Stored { var list = [Release]() }
            struct Shared { static let list = [Release]() }
            """)
        ])
        #expect(Set(analysis.typeEdges.map { Self.path($0.source) }) == ["Stored", "Shared"])
    }
}
