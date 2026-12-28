//
//  LocalTypealiasTests.swift
//  SwiftCodeMetricsTests
//
//  A typealias declared in a body or a closure stands for its target there
//  (Spec §7.3).
//

import SwiftCodeMetrics
import Testing

@Suite("Typealiases declared in a body (Spec §7.3)")
struct LocalTypealiasTests {
    /// Members of `Host` that declare `typealias Slot = Int` and use it.
    static let members = [
        "func pick() { typealias Slot = Int; let one: Slot? = nil }",
        "func pick() { let one: Slot? = nil; typealias Slot = Int }",
        "func pick(_ flag: Bool) { if flag { typealias Slot = Int; let one: Slot? = nil } }",
        "func pick() { let work = { typealias Slot = Int; let one: Slot? = nil } }",
        "func pick() { typealias Slot = Int; func inner() { let one: Slot? = nil } }",
        "func pick() { typealias Slot = Int; struct Deep { var one: Slot? } }",
        "func pick() { typealias Part = Int; typealias Slot = Part; let one: Slot? = nil }",
        "init() { typealias Slot = Int; let one: Slot? = nil }",
        "var made: Int { typealias Slot = Int; let one: Slot? = nil; return 1 }",
        "let made: Int = { typealias Slot = Int; let one: Slot? = nil; return 1 }()"
    ]

    /// Every reference spelled `name`, from functions and declarations.
    private static func references(_ analysis: ModuleAnalysis, named name: String = "Slot") -> [TypeReference] {
        (analysis.functions.flatMap(\.typeReferences) + analysis.types.flatMap(\.declarationTypeReferences))
            .filter { $0.spelling == name }
    }

    @Test("the name is the alias's target, not a module type of that name", arguments: members)
    func shadowing(member: String) {
        let analysis = Modules.analysis("App", [("A.swift", "struct Slot {}\nstruct Host { \(member) }")])
        let references = Self.references(analysis)

        #expect(references.isEmpty == false)
        #expect(references.allSatisfy { $0.bucket == .platform && $0.resolvedName == "Int" })
        #expect(analysis.typeEdges.isEmpty)
    }

    @Test("the name is no outside type", arguments: members)
    func externalNames(member: String) {
        let analysis = Modules.analysis("App", [("A.swift", "struct Host { \(member) }")])

        #expect(analysis.types.allSatisfy { $0.coupling.externalNameCount == 0 })
    }

    @Test("a target of the module gives the edge")
    func moduleTargets() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Item {}
            struct Slot { struct Part {} }
            struct Host {
                func pick() { typealias Short = Slot; let one: Short? = nil; let two: Short.Part? = nil }
                func own() { typealias Slot = App.Slot; let one: Slot? = nil }
                func signature(_ item: Item) { typealias Item = Int; let one: Item? = nil }
            }
            """)
        ])

        #expect(Self.references(analysis, named: "Short").map(\.target?.path) == [["Slot"]])
        #expect(Self.references(analysis, named: "Short.Part").map(\.target?.path) == [["Slot", "Part"]])
        #expect(Self.references(analysis).allSatisfy { $0.target?.path == ["Slot"] })
        #expect(Self.references(analysis, named: "Item").map(\.target?.path) == [["Item"], nil])
    }

    @Test("the innermost scope wins, whether it declares a type or a typealias")
    func innermost() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func outer(_ flag: Bool) {
                struct Slot {}
                if flag { typealias Slot = Int; let one: Slot? = nil } else { let one: Slot? = nil }
            }
            func other(_ flag: Bool) {
                typealias Slot = Int
                if flag { struct Slot {}; let one: Slot? = nil } else { let one: Slot? = nil }
            }
            """)
        ])

        let outer = Modules.record("outer(_:)", in: analysis)?.typeReferences.filter { $0.spelling == "Slot" }
        #expect(outer?.map(\.bucket) == [.platform, .module])
        let other = Modules.record("other(_:)", in: analysis)?.typeReferences.filter { $0.spelling == "Slot" }
        #expect(other?.map(\.bucket) == [.module, .platform])
    }

    @Test("the target is read where the alias is written")
    func positions() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {}
            struct Host {
                struct Part {}
                func pick() {
                    typealias Mine = Part
                    typealias Far = Slot
                    struct Deep {
                        struct Part {}
                        func own<Slot>(_ slot: Slot) { let one: Mine? = nil; let two: Far? = nil }
                    }
                }
            }
            """)
        ])

        #expect(Self.references(analysis, named: "Mine").map(\.target?.path) == [["Host", "Part"]])
        #expect(Self.references(analysis, named: "Far").map(\.target?.path) == [["Slot"]])
    }

    @Test("in a method of a local type, its nested type is nearer than an alias around the type")
    func searchOrder() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func outer() {
                typealias Slot = Int
                struct Deep {
                    struct Slot {}
                    func own() { typealias Slot = String; let one: Slot? = nil }
                    func other() { let one: Slot? = nil }
                }
            }
            """)
        ])
        let own = Modules.record("own()", in: analysis)?.typeReferences.first { $0.spelling == "Slot" }
        let other = Modules.record("other()", in: analysis)?.typeReferences.first { $0.spelling == "Slot" }

        #expect(own?.resolvedName == "String")
        #expect(other?.target?.path == ["Deep", "Slot"])
    }

    @Test("a generic parameter behind an alias is no coupling")
    func generics() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Host<Element> {
                func pick<Key>(_ key: Key) {
                    typealias One = Key
                    typealias Two = Element
                    typealias Pair<Third> = [Third]
                    let one: One? = nil
                    let two: Two? = nil
                    let three: Pair<Int>? = nil
                }
            }
            """)
        ])

        #expect(Self.references(analysis, named: "One").isEmpty)
        #expect(Self.references(analysis, named: "Two").isEmpty)
        #expect(Modules.type("Host", in: analysis)?.coupling.externalNameCount == 0)
    }

    @Test("a closure alias makes a closure parameter")
    func closures() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Done {}
            func outer() {
                typealias Done = () -> Void
                typealias Later = Done
                func inner(_ done: Done, _ later: @escaping Later) {}
            }
            func plain(_ done: Done) {}
            """)
        ])

        #expect(Modules.record("inner(_:_:)", in: analysis)?.parameters?.closureParameterCount == 2)
        #expect(Modules.record("plain(_:)", in: analysis)?.parameters?.closureParameterCount == 0)
    }

    @Test("a local class inherits through an alias")
    func superclasses() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            class Base { struct Part {} }
            class Parent {}
            func outer() {
                typealias Parent = Base
                class Sub: Parent { var one: Part? }
            }
            """)
        ])

        #expect(Self.references(analysis, named: "Part").map(\.target?.path) == [["Base", "Part"]])
        #expect(analysis.typeEdges.allSatisfy { $0.target.path != ["Parent"] })
    }

    @Test("each clause of a #if sees its own alias, and different targets are ambiguous after it")
    func conditionalClauses() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {}
            struct Item {}
            func pick() {
                #if DEBUG
                typealias Slot = Int
                typealias Item = Int
                let one: Slot? = nil
                #else
                typealias Item = String
                let one: Slot? = nil
                #endif
                let two: Item? = nil
            }
            """)
        ])

        #expect(Self.references(analysis).map(\.bucket) == [.platform, .module])
        #expect(Self.references(analysis, named: "Item").map(\.resolution) == [.ambiguous])
    }

    @Test("an alias in a top-level statement stays in it")
    func topLevelCode() {
        let analysis = Modules.analysis("App", [
            ("main.swift", """
            struct Slot {}
            do { typealias Slot = Int; typealias Part = Int }
            struct Host { var one: Slot?; var two: Part? }
            """)
        ])

        #expect(Self.references(analysis).map(\.target?.path) == [["Slot"]])
        #expect(Self.references(analysis, named: "Part").map(\.bucket) == [.external])
    }
}
