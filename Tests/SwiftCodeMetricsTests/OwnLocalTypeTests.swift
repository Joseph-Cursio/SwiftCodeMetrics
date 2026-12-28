//
//  OwnLocalTypeTests.swift
//  SwiftCodeMetricsTests
//
//  A name written in a body or a closure reaches the types declared there,
//  not only from the functions nested in it (Spec §7.3).
//

import SwiftCodeMetrics
import Testing

@Suite("Local types named where they are declared (Spec §7.3)")
struct OwnLocalTypeTests {
    /// Members of `Host` that declare a `Slot` and name it beside it.
    static let members = [
        "func pick() { struct Slot {}; let one: Slot? = nil }",
        "func pick() { let one: Slot? = nil; struct Slot {} }",
        "func pick(_ flag: Bool) { if flag { struct Slot {}; let one: Slot? = nil } }",
        "func pick() { let work = { struct Slot {}; let one: Slot? = nil } }",
        "func pick() { struct Slot {}; func inner() { let one: Slot? = nil } }",
        "init() { struct Slot {}; let one: Slot? = nil }",
        "var made: Int { struct Slot {}; let one: Slot? = nil; return 1 }",
        "var made: Int { get { struct Slot {}; let one: Slot? = nil; return 1 } }",
        "var made = 1 { didSet { struct Slot {}; let one: Slot? = nil } }",
        "subscript(at: Int) -> Int { struct Slot {}; let one: Slot? = nil; return at }",
        "let made: Int = { struct Slot {}; let one: Slot? = nil; return 1 }()",
        "let made: Int = { struct Slot {}; let one: Slot? = nil; if one == nil { return 1 }; return 2 }()"
    ]

    /// Every reference spelled `Slot`, from functions and declarations.
    private static func references(_ analysis: ModuleAnalysis) -> [TypeReference] {
        (analysis.functions.flatMap(\.typeReferences) + analysis.types.flatMap(\.declarationTypeReferences))
            .filter { $0.spelling == "Slot" }
    }

    @Test("the name is the local type, not a module type of that name", arguments: members)
    func shadowing(member: String) {
        let analysis = Modules.analysis("App", [("A.swift", "struct Slot {}\nstruct Host { \(member) }")])
        let references = Self.references(analysis)

        #expect(references.isEmpty == false)
        #expect(references.allSatisfy { $0.target?.localTo != nil })
        #expect(analysis.typeEdges.isEmpty)
    }

    @Test("the name is no outside type", arguments: members)
    func externalNames(member: String) {
        let analysis = Modules.analysis("App", [("A.swift", "struct Host { \(member) }")])

        #expect(Self.references(analysis).allSatisfy { $0.bucket == .module })
        #expect(Modules.type("Host", in: analysis)?.coupling.externalNameCount == 0)
    }

    @Test("a signature doesn't see the body's types")
    func signatures() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {}
            struct Host { func pick(_ slot: Slot) -> Slot? { struct Slot {}; return nil } }
            """)
        ])

        #expect(Self.references(analysis).map(\.target?.localTo) == [nil, nil])
        #expect(analysis.typeEdges.map(\.target.path) == [["Slot"]])
    }

    @Test("in a method of a local type, its own type is nearer than the type's nested one")
    func searchOrder() throws {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func outer() {
                struct Slot {}
                struct Deep {
                    struct Slot {}
                    func own() { struct Slot {}; let one: Slot? = nil; func inner() { let one: Slot? = nil } }
                    func other() { let one: Slot? = nil }
                }
                let one: Slot? = nil
            }
            """)
        ])
        func target(_ name: String) throws -> TypeKey? {
            try #require(Modules.record(name, in: analysis)).typeReferences.first { $0.spelling == "Slot" }?.target
        }

        #expect(try target("own()")?.localTo?.text == "func outer() / Deep::func own()")
        #expect(try target("inner()")?.localTo?.text == "func outer() / Deep::func own()")
        #expect(try target("other()")?.path == ["Deep", "Slot"])
        #expect(try target("outer()")?.path == ["Slot"])
    }

    @Test("the other clauses of a #if don't see a clause's type, and code outside the #if does", arguments: [
        ("struct Slot {}; let one: Slot? = nil", "let one: Slot? = nil", [true, false, true]),
        ("let one: Slot? = nil", "struct Slot {}; let one: Slot? = nil", [false, true, true]),
        ("struct Slot {}; let one: Slot? = nil", "struct Slot {}; let one: Slot? = nil", [true, true, true]),
        ("func inner() { let one: Slot? = nil }", "struct Slot {}; let one: Slot? = nil", [true, true, false])
    ])
    func conditionalClauses(first: String, second: String, isLocal: [Bool]) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {}
            func pick() {
                #if DEBUG
                \(first)
                #else
                #if os(macOS)
                \(second)
                #endif
                #endif
                let last: Slot? = nil
            }
            """)
        ])

        #expect(Self.references(analysis).map { $0.target?.localTo != nil } == isLocal)
        #expect(analysis.types.map(\.key.path) == [["Slot"], ["Slot"]])
    }

    @Test("a method's own type hides a closure typealias of the type around it")
    func hiddenTypealias() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func outer() {
                struct Deep {
                    typealias Done = () -> Void
                    func own() { struct Done {}; func inner(_ done: Done) {} }
                    func other() { func plain(_ done: Done) {} }
                }
            }
            """)
        ])

        #expect(Modules.record("inner(_:)", in: analysis)?.parameters?.closureParameterCount == 0)
        #expect(Modules.record("plain(_:)", in: analysis)?.parameters?.closureParameterCount == 1)
    }

    @Test("a typealias in a local type names the local types it sees")
    func typealiasTargets() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {}
            func outer() {
                struct Slot {}
                struct Deep { typealias Item = Slot; func own() { let one: Item? = nil } }
            }
            """)
        ])
        let item = Modules.record("own()", in: analysis)?.typeReferences.first { $0.spelling == "Item" }

        #expect(item?.target?.localTo?.text == "func outer()")
    }

    @Test("members of an enclosing local type are found past an own type of its name")
    func enclosingMembers() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func outer() {
                struct Deep {
                    static var count = 0
                    func own() { struct Deep {}; count += 1 }
                }
            }
            """)
        ])

        #expect(Modules.record("own()", in: analysis)?.commonCoupling?.statics == ["Deep.count"])
    }
}
