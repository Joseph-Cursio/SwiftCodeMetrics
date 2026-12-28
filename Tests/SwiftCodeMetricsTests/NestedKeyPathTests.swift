//
//  NestedKeyPathTests.swift
//  SwiftCodeMetricsTests
//
//  A key path names the type its leading components name: `\Shop.Item.name`
//  is about `Shop.Item` (Spec §7.3, §9.3).
//

import SwiftCodeMetrics
import Testing

@Suite("Key paths through nested types (Spec §7.3, §9.3)")
struct NestedKeyPathTests {
    /// A key path in `User`, and the references it gives.
    struct Example {
        let keyPath: String
        let reached: [String]
    }

    static let examples = [
        Example(keyPath: #"\Shop.Item.name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Shop.Item.name.count"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Shop.Item.Deep.size"#, reached: ["Shop.Item.Deep"]),
        Example(keyPath: #"\Shop.`Item`.name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Shop.Item[0]"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Shop.Item.self"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Shop.count"#, reached: ["Shop"]),
        // An uppercase property is no type.
        Example(keyPath: #"\Shop.Total.name"#, reached: ["Shop"]),
        // Typealiases, superclasses, generic types and extensions of outside types.
        Example(keyPath: #"\Shop.Mem.name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Sub.Part.size"#, reached: ["Base.Part"]),
        Example(keyPath: #"\Shop.Box<Int>.name"#, reached: ["Shop.Box", "Int"]),
        Example(keyPath: #"\Box<Int>.Item.name"#, reached: ["Box.Item", "Int"]),
        Example(keyPath: #"\String.Limits.top"#, reached: ["String.Limits"]),
        Example(keyPath: #"\String.count"#, reached: ["String"]),
        // Module qualifiers.
        Example(keyPath: #"\App.Shop.Item.name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\App::Shop.Item.name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\Foundation.URL.path"#, reached: ["URL"]),
        Example(keyPath: #"\Lib.Item.name"#, reached: ["Item"]),
        Example(keyPath: #"\App.Deps.first"#, reached: ["HasA", "HasB"]),
        // Parentheses, and a metatype.
        Example(keyPath: #"\(Shop).Item.name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\(Shop.Item).Deep.size"#, reached: ["Shop.Item.Deep"]),
        Example(keyPath: #"\Shop.Item.Type.shared"#, reached: ["Shop.Item"]),
        // Forms that were right already.
        Example(keyPath: #"\(Shop.Item).name"#, reached: ["Shop.Item"]),
        Example(keyPath: #"\[Shop.Item].count"#, reached: ["Array", "Shop.Item"]),
        Example(keyPath: #"\.name"#, reached: [])
    ]

    private static let declarations = """
    import Foundation
    import Lib
    struct Shop {
        struct Item { let name: String; struct Deep { var size = 1 }; enum `Type` { case one } }
        struct Box<Value> { var name: Value }
        typealias Mem = Item
        var Total: Item
        var count = 1
    }
    struct Box<Value> { struct Item { var name = 1 } }
    protocol HasA { var first: Int { get } }
    protocol HasB {}
    typealias Deps = HasA & HasB
    class Base { struct Part { var size = 1 } }
    class Sub: Base {}
    extension String { struct Limits { var top = 1 } }

    """

    /// What the references of `run()` or of `User` reach.
    private static func reached(_ references: [TypeReference]) -> [String?] {
        references.map { $0.target?.path.joined(separator: ".") ?? $0.resolvedName }
    }

    @Test("a body's reference and edge go to the nested type", arguments: examples)
    func bodies(example: Example) {
        let source = Self.declarations + "struct User { func run() { _ = \(example.keyPath) } }"
        let analysis = Modules.analysis("App", [("A.swift", source)])
        let references = Modules.record("run()", in: analysis)?.typeReferences ?? []
        let targets = analysis.typeEdges.filter { $0.source.path == ["User"] }.map(\.target.path)

        #expect(Self.reached(references) == example.reached)
        #expect(targets == references.compactMap(\.target?.path))
    }

    @Test("so does a stored property's initial value", arguments: examples)
    func initialValues(example: Example) {
        let source = Self.declarations + "struct User { let made = \(example.keyPath) }"
        let analysis = Modules.analysis("App", [("A.swift", source)])

        #expect(Self.reached(Modules.type("User", in: analysis)?.declarationTypeReferences ?? []) == example.reached)
    }

    @Test("a key path rooted at the type uses its property", arguments: [
        #"\Slot.Part.size"#, #"\Part.size"#, #"\Self.size"#, #"\App.Slot.Part.size"#, #"\Slot.Mine.size"#,
        #"\Slot.Part.size.description"#, #"\(Slot.Part).size"#, #"\(Part).size"#
    ])
    func cohesion(keyPath: String) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {
                typealias Mine = Part
                struct Part {
                    var size = 1
                    func first() -> Any { \(keyPath) }
                    func second() -> Int { size }
                }
            }
            """)
        ])
        let cohesion = Modules.type("Slot.Part", in: analysis)?.cohesion

        #expect(cohesion?.lcom4 == 1)
        #expect(cohesion?.isolatedMembers.isEmpty == true)
    }

    @Test("a key path through another type of that name doesn't", arguments: [
        #"\(size: Int, Int).size"#, #"\Part[0].size"#, #"\Slot.Part.Type.size"#, #"\Lib::Part.size"#,
        #"\Other.Part.size"#, #"\Slot.other.size"#, #"\Slot.Part.Deep.size"#
    ])
    func otherTypes(keyPath: String) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Other { struct Part { var size = 1 } }
            struct Slot {
                var other: Other.Part
                struct Part {
                    struct Deep { var size = 1 }
                    var size = 1
                    func first() -> Any { \(keyPath) }
                    func second() -> Int { size }
                }
            }
            """)
        ])
        let part = analysis.types.first { $0.key.path == ["Slot", "Part"] }

        #expect(part?.cohesion.isolatedMembers.count == 1)
    }

    @Test("in a local type, its number is no part of the key path")
    func localTypes() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            func pick(_ flag: Bool) {
                if flag { struct Slot { struct Part { var size = 1 } } } else {
                    struct Slot { struct Part { var size = 1; func first() -> Any { \\Slot.Part.size } } }
                }
            }
            """)
        ])

        #expect(Self.reached(Modules.record("first()", in: analysis)?.typeReferences ?? []).last == "Slot #2.Part")
        #expect(analysis.types.flatMap(\.cohesion.isolatedMembers).isEmpty)
    }

    @Test("a nearer declaration of the type's path is another type", arguments: [
        "typealias Slot = Other; return \\Slot.Part.size",
        "struct Slot { struct Part { var size = 1 } }; return \\Slot.Part.size",
        "do { struct Slot { struct Part { var size = 1 } }; return \\Slot.Part.size }"
    ])
    func nearerTypes(body: String) {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Other { struct Part { var size = 1 } }
            struct Slot {
                struct Part {
                    var size = 1
                    func first() -> Any { \(body) }
                    func second() -> Int { size }
                }
            }
            """)
        ])
        let part = analysis.types.first { $0.key.path == ["Slot", "Part"] && $0.key.localTo == nil }

        #expect(part?.cohesion.isolatedMembers.count == 1)
    }

    @Test("a key path without a root, or with an unnamed one, isn't the type's")
    func otherRoots() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot {
                var size = 1
                var other = 2
                var third = 3
                func first() -> [Any] { [\\.size.other, \\(third: Int, Int).third] }
                func second() -> Int { size + other + third }
            }
            """)
        ])

        #expect(Modules.type("Slot", in: analysis)?.cohesion.rootlessKeyPathNames == ["size"])
    }

    @Test("a key path to the type counts where its name has no single meaning", arguments: [
        // `#if` variants with different access are two types.
        """
        #if DEBUG
        private struct Part { var size = 1; func first() -> Any { \\Part.size }; func second() -> Int { size } }
        #else
        struct Part {}
        #endif
        """,
        // The extended type is unknown, so `Part` can't be found through it.
        """
        struct Slot {}
        extension Slot.State {
            struct Part { var size = 1; func first() -> Any { \\Part.size }; func second() -> Int { size } }
        }
        """
    ])
    func indefiniteNames(source: String) {
        let analysis = Modules.analysis("App", [("A.swift", source)])

        #expect(analysis.types.contains { $0.cohesion.lcom4 == 1 })
        #expect(analysis.types.flatMap(\.cohesion.isolatedMembers).isEmpty)
    }

    @Test("a property named Type is listed for a key path without a root")
    func metatypeNames() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Slot { var `Type` = 1; func first(_ all: [Slot]) -> [Int] { all.map(\\.`Type`) } }
            """)
        ])

        #expect(Modules.type("Slot", in: analysis)?.cohesion.rootlessKeyPathNames == ["Type"])
    }
}
