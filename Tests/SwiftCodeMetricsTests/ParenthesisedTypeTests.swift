//
//  ParenthesisedTypeTests.swift
//  SwiftCodeMetricsTests
//
//  Parentheses around a type change nothing: `(Item)` is `Item`
//  (Spec §7.3).
//

import SwiftCodeMetrics
import Testing

@Suite("Parentheses around a type (Spec §7.3)")
struct ParenthesisedTypeTests {
    /// What a module gives, without the texts that keep parentheses.
    struct Digest: Equatable {
        let references: [[TypeReference]]
        let declared: [[TypeReference]]
        let edges: [TypeCoupling]
        let types: [TypeKey]
        let lcom4: [Int?]
        let calls: [[String]]
        let closures: [Int?]
        let inouts: [Int?]
        let conformances: [[ConformanceFact]]
        let superclasses: [TypeKey?]
        let extended: [[String]]

        init(_ source: String) {
            let analysis = Modules.analysis("App", [("A.swift", source)])
            references = analysis.functions.map { Self.placeless($0.typeReferences) }
            declared = analysis.types.map { Self.placeless($0.declarationTypeReferences) }
            edges = analysis.typeEdges
            types = analysis.types.map(\.key)
            lcom4 = analysis.types.map(\.cohesion.lcom4)
            calls = analysis.functions.map { Modules.headline($0) }
            closures = analysis.functions.map { $0.parameters?.closureParameterCount }
            inouts = analysis.functions.map { $0.parameters?.inoutParameterCount }
            conformances = analysis.types.map(\.conformances)
            superclasses = analysis.types.map(\.superclass)
            extended = analysis.types.map { $0.extensions.map(\.extendedType) }
        }

        /// The references without where they are written, which parentheses move.
        private static func placeless(_ references: [TypeReference]) -> [TypeReference] {
            references.map { reference in
                var copy = reference
                copy.utf8Offset = 0
                return copy
            }
        }
    }

    private static let declarations = """
    protocol HasA { func a() }
    protocol HasB {}
    protocol HasC {}
    class Base { var size = 1; func grow() { size += 1 } }
    struct Box<Value> { var value: Value }
    struct Item: HasA {
        var top = 1
        func a() {}
        static func make() -> Item { Item() }
        struct Part { var size = 1; struct Tip {} }
    }
    enum Names { typealias Tagged = HasB }

    """

    /// Programs that the compiler accepts, with `‹` and `›` for the parentheses.
    static let programs = [
        // Targets of typealiases: top-level, member and local, once and twice.
        "typealias Other = ‹Item›; struct Host { func run(_ one: Other) -> Int { one.top } }",
        "typealias Other = ‹‹Item››; struct Host { func run(_ one: Other) -> Int { one.top } }",
        "typealias Other = ‹Item.Part›; struct Host { func run(_ one: Other) -> Int { one.size } }",
        "struct Host { typealias Other = ‹Item›; func run(_ one: Other) -> Int { one.top } }",
        "struct Host { func run() { typealias Other = ‹Item›; let one: Other? = nil; _ = one } }",
        "typealias Other = ‹Item›; struct Host { func run() { _ = Other.make() } }",
        "typealias Other = ‹Item›; extension Other { func run() -> Int { top } }",
        "typealias Other = ‹Item›?; struct Host { func run(_ one: Other) { one?.a() } }",
        "typealias Other = ‹Base›; class Host: Other { func run() -> Int { size } }",
        "typealias Other = ‹HasA›; struct Host: Other { func a() {} }",
        "typealias Other<Value> = ‹Box<Value>›; struct Host { func run(_ one: Other<Int>) -> Int { one.value } }",
        "typealias Other<Value> = [‹Value›]; struct Host { func run(_ one: Other<Int>) -> Int { one[0] } }",
        "typealias Done = ‹() -> Void›; struct Host { func run(_ done: Done) { done() } }",
        // Compositions.
        "typealias Deps = ‹HasA & HasB›; struct Host { let deps: Deps; func run() { deps.a() } }",
        "typealias Deps = ‹HasA & HasB› & HasC; struct Host { let deps: Deps; func run() { deps.a() } }",
        "typealias Deps = any ‹HasA & HasB›; struct Host { let deps: Deps; func run() { deps.a() } }",
        // Inheritance clauses, extensions, properties and member types.
        "struct Host: ‹HasA & HasB› { func a() {} }",
        "class Host: ‹Base› { func run() -> Int { size }; func reset() { size = 0 } }",
        "enum Host: ‹Int› { case one }",
        "extension ‹Item› { func run() -> Int { top } }",
        "extension ‹Item›: HasB {}",
        "typealias Other<Value> = ‹Box<Value>›; extension Other: HasB {}",
        "typealias Other<Value> = Box<‹Value›>; extension Other: HasB {}",
        "typealias Other<Value> = [‹Value›]; extension Other: HasB {}",
        "typealias Other<Value> = ‹Value›?; extension Other: HasB {}",
        "typealias Other<Key: Hashable, Value> = [‹Key›: ‹Value›]; extension Other: HasB {}",
        "extension ‹Item›.Part { struct Deep {}; func run(_ deep: Deep) -> Int { size } }",
        "extension Box<‹Item›> { func run() -> Int { value.top } }",
        "struct Host: ‹Names›.Tagged {}",
        "extension ‹Item.Part› { struct Deep {}; func run(_ deep: Deep) -> Int { size } }",
        "struct Host { let one: ‹Item›; func run() { one.a() } }",
        "struct Host { let one: ‹any HasA›?; func run() { one?.a() } }",
        "struct Host { func run() { let one: ‹Item›.Part? = nil; _ = one } }",
        "struct Host { func run() { let one: ‹Item›.Part.Tip? = nil; _ = one } }",
        "struct Host { func run(_ done: @escaping ‹() -> Void›) { done() } }",
        "struct Host { func run(_ one: ‹inout Item›) { one.top += 1 } }",
        "class Host { static let shared: ‹Host› = .init(); func run() { Host.shared.run() } }"
    ]

    @Test("a program with them gives the same as without", arguments: programs)
    func same(program: String) {
        let plain = program.replacing("‹", with: "").replacing("›", with: "")
        let written = program.replacing("‹", with: "(").replacing("›", with: ")")

        #expect(Digest(Self.declarations + written) == Digest(Self.declarations + plain))
    }

    @Test("a use of the typealias reaches its target")
    func target() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Item {}
            struct Host {
                typealias Member = (Item)
                func run() { let one: Member? = nil }
            }
            """)
        ])
        let references = Modules.record("run()", in: analysis)?.typeReferences ?? []

        #expect(references.contains { $0.spelling == "Member" && $0.target?.path == ["Item"] })
    }

    @Test("an optional closure's parentheses don't hide it", arguments: ["(() -> Void)?", "(() -> Void)!"])
    func closures(type: String) {
        let analysis = Modules.analysis("App", [("A.swift", "struct Host { func run(_ done: \(type)) {} }")])

        #expect(Modules.record("run(_:)", in: analysis)?.parameters?.closureParameterCount == 1)
    }

    @Test("a tuple is still no named type")
    func tuples() {
        let analysis = Modules.analysis("App", [
            ("A.swift", """
            struct Item {}
            typealias Pair = (Item, Item)
            typealias Nothing = ()
            struct Host { func run(_ pair: Pair, _ nothing: Nothing) {} }
            """)
        ])

        #expect(Modules.record("run(_:_:)", in: analysis)?.typeReferences.isEmpty == true)
    }

    @Test("a file-private type and its extension stay file-private", arguments: [
        "private struct Item { var top = 1 }\nextension ‹Item› { func run() -> Int { top } }",
        "private struct Item { struct Part { var top = 1 } }\nextension ‹Item›.Part { func run() -> Int { top } }",
        "struct Item {}\nextension ‹Item› { fileprivate struct Deep {} }\nextension Item.Deep { func run() {} }"
    ])
    func privateTypes(program: String) {
        let keys = [("", ""), ("(", ")")].map { open, close in
            let source = program.replacing("‹", with: open).replacing("›", with: close)
            return Modules.record("run()", in: Modules.analysis("App", [("A.swift", source)]))?.key
        }

        #expect(keys[0]?.file == "A.swift")
        #expect(keys[0] == keys[1])
    }
}
