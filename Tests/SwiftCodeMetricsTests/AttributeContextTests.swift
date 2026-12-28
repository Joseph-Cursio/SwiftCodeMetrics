//
//  AttributeContextTests.swift
//  SwiftCodeMetricsTests
//
//  What a closure in an attribute's argument declares is local to the
//  attribute, whatever member the attribute is on (Spec §2.2, issue 18).
//

import SwiftCodeMetrics
import Testing

@Suite("Declarations in attribute arguments (Spec §2.2)")
struct AttributeContextTests {
    /// A type with an attribute on a member, and the context its argument is.
    struct Host: Sendable, CustomTestStringConvertible {
        /// The type, with `@Note` where the attribute goes.
        let text: String
        /// The key of the attribute's context.
        let context: String

        /// The type.
        var testDescription: String {
            text
        }
    }

    static let hosts = [
        Host(text: "enum Host { @Note case one }", context: "Host::case one <attributes>"),
        Host(
            text: "enum Host { @Note indirect case one(Host), two(Host) }",
            context: "Host::case one, two <attributes>"
        ),
        Host(text: "enum Host { @Note case `default`(Int) }", context: "Host::case `default` <attributes>"),
        Host(text: "protocol Host { @Note associatedtype Item }", context: "Host::associatedtype Item <attributes>"),
        Host(text: "struct Host { @Note static var one = 1 }", context: "Host::static var one <attributes>"),
        Host(text: "enum Host {\n#if DEBUG\n@Note\n#endif\ncase one }", context: "Host::case one <attributes>"),
        Host(
            text: "private enum Host { @Note case one }",
            context: "Host::case one <attributes> @ A.swift"
        )
    ]

    /// The analysis of `host` with `body` in the attribute's closure.
    private static func analysis(_ host: Host, _ body: String) -> ModuleAnalysis {
        let text = host.text.replacingOccurrences(of: "@Note", with: "@Note({ \(body) })")
        return Modules.analysis("App", [("A.swift", text)])
    }

    @Test("a type in the argument is local to the attribute", arguments: hosts)
    func localTypes(host: Host) {
        let analysis = Self.analysis(host, "struct Inner { func run() {} }")
        let inner = analysis.types.map(\.key).filter { $0.path.last == "Inner" }

        #expect(inner.map(\.path) == [["Inner"]])
        #expect(inner.map(\.localTo?.text) == ["<context> App::" + host.context])
        #expect(Modules.type("Host", in: analysis)?.sizes.nom == 0)
    }

    @Test("two cases that differ in their labels keep their types and functions apart")
    func overloadedCases() {
        let note = "@Note({ struct Inner { func run() {} } })"
        let analysis = Modules.analysis("App", [
            ("A.swift", "enum Host { \(note) case one(a: Int); \(note) case one(b: Int) }")
        ])
        let run = "Host::case one <attributes> / Inner::func run()"

        #expect(analysis.types.map(\.key.path) == [["Host"], ["Inner"], ["Inner #2"]])
        #expect(analysis.functions.map(\.key.text) == [run, run + " #2"])
    }

    @Test("a function in the argument is no member of the type", arguments: hosts)
    func localFunctions(host: Host) {
        let analysis = Self.analysis(host, "func run(_ flag: Bool) { if flag {} }")
        let run = Modules.record("run(_:)", in: analysis)

        #expect(run?.key.text.hasPrefix(host.context + " / func run(_: Bool)") == true)
        #expect(Modules.type("Host", in: analysis)?.sizes.nom == 0)
    }
}
