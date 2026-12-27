//
//  RawIdentifierPathTests.swift
//  SwiftCodeMetricsTests
//
//  Types nested in an extension of another module's type whose name holds a
//  dot, such as `v1.0` (SE-0451): the dot doesn't split the name (Spec §2.2,
//  §7.3, issue 10).
//

import SwiftCodeMetrics
import Testing

@Suite("Raw identifiers with a dot (Spec §7.3)")
struct RawIdentifierPathTests {
    private static let extensions = """
    import Core
    typealias Old = `v0.9`
    struct Mine {}
    extension `v1.0` { struct Tag { struct Deep {} }; typealias Label = Mine }
    extension Core.`v1.0` { struct Second {} }
    extension Outer.`v2.0` { struct Mark {} }
    extension Old { struct Past {} }
    extension String { struct `a.b` { struct In {} } }
    """

    @Test("a reference reaches the nested type", arguments: [
        ("`v1.0`.Tag", ["v1.0", "Tag"]),
        ("`v1.0`.Tag.Deep", ["v1.0", "Tag", "Deep"]),
        ("Core.`v1.0`.Tag", ["v1.0", "Tag"]),
        ("Core::`v1.0`.Tag", ["v1.0", "Tag"]),
        ("`v1.0`.Second", ["v1.0", "Second"]),
        ("`v1.0`.Label", ["Mine"]),
        ("Outer.`v2.0`.Mark", ["Outer", "v2.0", "Mark"]),
        ("Old.Past", ["v0.9", "Past"]),
        ("String.`a.b`.In", ["String", "a.b", "In"])
    ])
    func nestedTypes(name: String, path: [String]) {
        let analysis = Modules.analysis("App", [
            ("A.swift", Self.extensions),
            ("B.swift", "import Core\nstruct Desk { var tag: \(name)? }")
        ])

        #expect(analysis.typeEdges.filter { $0.source.path == ["Desk"] }.map(\.target.path) == [path])
    }

    @Test("a call and a static read in a body give what a plain name gives", arguments: ["V3", "V3.0"])
    func expressions(name: String) throws {
        let analysis = Modules.analysis("App", [
            ("A.swift", "import Core\nextension `\(name)` { final class Tag { static let shared = Tag() } }"),
            ("B.swift", "import Core\nstruct Desk { func use() { _ = `\(name)`.Tag(); _ = `\(name)`.Tag.shared } }")
        ])
        let use = try #require(Modules.record("use()", in: analysis))

        #expect(analysis.typeEdges.filter { $0.source.path == ["Desk"] }.map(\.target.path) == [[name, "Tag"]])
        #expect(Modules.headline(use) == ["\(name).Tag.init()"])
        #expect(use.commonCoupling?.singletons == ["\(name).Tag.shared"])
    }

    @Test("extensions of one such type form one group, apart from a plain name's")
    func groups() {
        let analysis = Modules.analysis("App", [
            ("A.swift", Self.extensions),
            ("B.swift", "import Core\nextension v1 { struct Tag {} }")
        ])
        let groups = analysis.types.filter { $0.kind == .extensionGroup }.map(\.key.path)

        #expect(Set(groups) == [["v1.0"], ["Outer", "v2.0"], ["v0.9"], ["String"], ["v1"]])
        #expect(analysis.types.filter { $0.key.path.last == "Tag" }.map(\.key.path) == [["v1.0", "Tag"], ["v1", "Tag"]])
    }

    @Test("an undeclared name keeps its spelling and counts as one outside name")
    func outsideName() throws {
        let analysis = Modules.analysis("App", [
            ("A.swift", "import Core\nstruct Desk { var old: `v1.0`?; var new: Outer.`v2.0`? }")
        ])
        let desk = try #require(Modules.type("Desk", in: analysis))
        let outside = desk.declarationTypeReferences.filter { $0.bucket == .external }

        #expect(outside.map(\.resolvedName) == ["v1.0", "Outer.v2.0"])
        #expect(desk.coupling.externalNameCount == 2)
    }

    @Test("a raw name spelled like a nested platform type isn't that type")
    func platformLookalike() throws {
        let analysis = Modules.analysis("App", [
            ("A.swift", "import Core\nstruct Desk { var own: `String.Index`; var platform: String.Index }")
        ])
        let desk = try #require(Modules.type("Desk", in: analysis))

        #expect(desk.declarationTypeReferences.map(\.bucket) == [.external, .platform])
    }

    @Test("private types of one raw name in two files keep their members apart", arguments: ["v1.0", "0...9"])
    func privateTypes(name: String) {
        let source = "private struct `\(name)` {}\nextension `\(name)` { func run() {} }"
        let analysis = Modules.analysis("App", [("A.swift", source), ("B.swift", source)])

        #expect(analysis.functions.map(\.key.file) == ["A.swift", "B.swift"])
    }

    @Test("an uppercase raw attribute name is a custom attribute")
    func attributeName() {
        let analysis = Modules.analysis("App", [("A.swift", "@`Note 1.0` struct Desk {}")])

        #expect(Modules.type("Desk", in: analysis)?.customAttributes == ["`Note 1.0`"])
    }
}
