//
//  WrapperNameTests.swift
//  SwiftCodeMetricsTests
//
//  Which attributes on a stored property give a `wrapper` edge (Spec §9.4,
//  issue 12): any that names a type of the module, whatever its spelling,
//  except the compiler's own.
//

import SwiftCodeMetrics
import Testing

@Suite("Property wrapper names (Spec §9.4)")
struct WrapperNameTests {
    private static let wrappers = """
    @propertyWrapper struct Clamped { var wrappedValue: Int }
    @propertyWrapper struct clamped { var wrappedValue: Int }
    @propertyWrapper struct _Clamped { var wrappedValue: Int }
    @propertyWrapper struct holder<Value> { var wrappedValue: Value }
    enum Outer { @propertyWrapper struct inner { var wrappedValue: Int } }
    typealias short = clamped
    struct Item {}
    """

    @Test("a wrapper of the module is found however its name is written", arguments: [
        ("@Clamped", ["Clamped"]),
        ("@`Clamped`", ["Clamped"]),
        ("@clamped", ["clamped"]),
        ("@`clamped`", ["clamped"]),
        ("@_Clamped", ["_Clamped"]),
        ("@short", ["clamped"]),
        ("@Outer.inner", ["Outer.inner"]),
        ("@lib.clamped", ["clamped"]),
        ("@lib::clamped", ["clamped"]),
        ("@holder<Item>", ["Item", "holder"])
    ])
    func spellings(attribute: String, targets: [String]) {
        let analysis = analysis("\(attribute) var level = 1")
        let edges = analysis.typeEdges.filter { $0.source.path == ["Dial"] }

        #expect(edges.map { $0.target.path.joined(separator: ".") }.sorted() == targets)
        #expect(edges.allSatisfy { $0.kinds == [.wrapper] })
    }

    @Test("a lowercase attribute the module doesn't declare names no type", arguments: [
        "@objc", "@available(macOS 14, *)", "@usableFromInline", "@other", "@_spi(Tools)", "@tools.other"
    ])
    func undeclared(attribute: String) throws {
        let dial = try #require(Modules.type("Dial", in: analysis("\(attribute) var level: Int")))

        #expect(dial.declarationTypeReferences.map(\.spelling) == ["Int"])
        #expect(dial.coupling.ceTotal == 0)
        #expect(dial.coupling.externalNameCount == 0)
        #expect(dial.coupling.unresolvedTypeRefCount == 0)
    }

    @Test("a generic argument counts, though the lowercase wrapper is another module's")
    func undeclaredGeneric() throws {
        let analysis = analysis("@other<Item> var level: Int")
        let dial = try #require(Modules.type("Dial", in: analysis))

        #expect(Modules.targets(of: dial, in: analysis) == ["Item"])
        #expect(dial.coupling.externalNameCount == 0)
    }

    @Test("the compiler's attribute wins over a type of its name, unless the name is qualified")
    func builtInNames() {
        let source = "@propertyWrapper struct safe { var wrappedValue: Int }\nstruct inline {}\n"

        for attribute in ["@safe", "@`safe`", "@inline(never)"] {
            let analysis = Modules.analysis("lib", [("A.swift", source + "struct Dial { \(attribute) var level = 1 }")])
            #expect(analysis.typeEdges.isEmpty, "\(attribute)")
        }
        let qualified = Modules.analysis("lib", [("A.swift", source + "struct Dial { @lib.safe var level = 1 }")])
        #expect(qualified.typeEdges.map(\.target.path) == [["safe"]])
    }

    @Test("customAttributes and hasKnownAttachedMacro read names without backticks")
    func backticks() throws {
        let analysis = Modules.analysis("Lib", [("A.swift", "@`Observable` final class Model { var level = 1 }")])
        let model = try #require(Modules.type("Model", in: analysis))

        #expect(model.customAttributes == ["Observable"])
        #expect(model.hasKnownAttachedMacro)
        let raw = Modules.analysis("Lib", [("A.swift", "@`Lib.Observable` final class Model {}")])
        #expect(Modules.type("Model", in: raw)?.hasKnownAttachedMacro == false)
    }

    @Test("a constant in type sugar in an initial value is no type, as in a function (Spec §7.3)")
    func constantInSugar() throws {
        let analysis = analysis("let isKnown = [EPERM].contains(1); let isItem = [Item].load()")
        let dial = try #require(Modules.type("Dial", in: analysis))

        #expect(Modules.targets(of: dial, in: analysis) == ["Item"])
        #expect(dial.coupling.externalNameCount == 0)
    }

    private func analysis(_ member: String) -> ModuleAnalysis {
        Modules.analysis("lib", [("A.swift", Self.wrappers), ("B.swift", "struct Dial { \(member) }")])
    }
}
