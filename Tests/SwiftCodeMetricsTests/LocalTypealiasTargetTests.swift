//
//  LocalTypealiasTargetTests.swift
//  SwiftCodeMetricsTests
//
//  What a typealias declared in a body reaches from where it is written,
//  and between `#if` clauses (Spec §7.3).
//

import SwiftCodeMetrics
import Testing

@Suite("What a typealias in a body reaches (Spec §7.3)")
struct LocalTypealiasTargetTests {
    /// A program, a spelling in it, and what each use of it reaches.
    struct Program {
        let name: String
        let reached: [String]
        let source: String
    }

    static let programs = [
        // The target resolves where the alias is written, not where it is used.
        Program(name: "Short", reached: ["Slot"], source: """
        struct Slot {}
        func pick() { typealias Short = Slot; do { typealias Slot = Int; let one: Short? = nil } }
        """),
        // Aliases of one name in nested scopes, or in a local type and a namesake, are no cycle.
        Program(name: "Slot", reached: ["Item", "Item"], source: """
        struct Item {}
        func pick() {
            typealias Slot = Item
            do { typealias Part = Slot; do { typealias Slot = Part; let one: Slot? = nil } }
        }
        """),
        Program(name: "Deep.Mem", reached: ["Item"], source: """
        struct Item {}
        struct Deep { typealias Mem = Item }
        func pick() { struct Deep { typealias Mem = App.Deep.Mem }; let one: Deep.Mem? = nil }
        """),
        // Generic parameters: the extended type's, and the alias's own.
        Program(name: "Two", reached: [], source: """
        struct Host<Element> {}
        extension Host { func pick() { typealias Two = Element; let one: Two? = nil } }
        """),
        Program(name: "Same", reached: [], source: """
        struct Third {}
        func pick() { typealias Same<Third> = Third; let one: Same<Int>? = nil }
        """),
        Program(name: "Third", reached: ["Third"], source: """
        struct Third {}
        func pick() { let one: Third? = nil; typealias Pair<Third> = [Third] }
        """),
        // The types around an extension of an unknown type.
        Program(name: "Short", reached: ["Feature.Helper"], source: """
        struct Feature { struct Helper {} }
        extension Feature.State { func pick() { typealias Short = Helper; let one: Short? = nil } }
        """),
        // A member typealias is no name outside its type.
        Program(name: "Part", reached: ["Part"], source: """
        struct Other { typealias Part = Int }
        struct Host { var one: Part? }
        """)
    ]

    /// The module path, or the platform or outside name, of each reference spelled `name`.
    private static func reached(_ name: String, in analysis: ModuleAnalysis) -> [String?] {
        (analysis.functions.flatMap(\.typeReferences) + analysis.types.flatMap(\.declarationTypeReferences))
            .filter { $0.spelling == name }
            .map { $0.target?.path.joined(separator: ".") ?? $0.resolvedName }
    }

    @Test("the alias stands for its target", arguments: programs)
    func targets(program: Program) {
        let analysis = Modules.analysis("App", [("A.swift", program.source)])

        #expect(Self.reached(program.name, in: analysis) == program.reached)
    }

    @Test("#if variants of a closure alias count only when they agree", arguments: [
        ("struct Done {}", "typealias Done = () -> Void", 0),
        ("typealias Done = () -> Void", "struct Done {}", 0),
        ("typealias Part = () -> Void; typealias Done = Part", "typealias Part = Int; typealias Done = Part", 0),
        ("typealias Part = Int; typealias Done = Part", "typealias Part = () -> Void; typealias Done = Part", 0),
        ("typealias Done = () -> Void", "typealias Done = () -> Void", 1)
    ])
    func conditionalClosures(first: String, second: String, count: Int) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func pick() {
                #if DEBUG
                \(first)
                #else
                \(second)
                #endif
                func inner(_ done: Done) {}
            }
            """)
        ])

        #expect(Modules.record("inner(_:)", in: analysis)?.parameters?.closureParameterCount == count)
    }

    @Test("a name in a #if clause sees no other clause through an alias outside the #if")
    func aliasesAroundConditions() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            typealias Done = Int
            func pick() {
                typealias Short = Done
                #if DEBUG
                func inner(_ done: Short) {}
                #else
                typealias Done = () -> Void
                func other(_ done: Short) {}
                #endif
            }
            """)
        ])

        #expect(Self.reached("Short", in: analysis) == ["Int"])
        #expect(Modules.record("inner(_:)", in: analysis)?.parameters?.closureParameterCount == 0)
        #expect(Modules.record("other(_:)", in: analysis)?.parameters?.closureParameterCount == 1)
    }
}
