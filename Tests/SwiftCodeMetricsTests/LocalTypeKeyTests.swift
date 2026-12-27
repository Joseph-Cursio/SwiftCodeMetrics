//
//  LocalTypeKeyTests.swift
//  SwiftCodeMetricsTests
//
//  A type inside a local type has no file in its key, even when it is
//  `private`: the enclosing function's key already sets it apart (Spec §2.2).
//

import SwiftCodeMetrics
import Testing

@Suite("Keys of types inside local types (Spec §2.2)")
struct LocalTypeKeyTests {
    /// A member of `Host` that declares a local `Inner`, and its key.
    struct Owner: Sendable, CustomTestStringConvertible {
        /// The member, with `BODY` where the local type goes.
        let text: String
        /// The key the local types are local to.
        let key: String

        /// The member.
        var testDescription: String {
            text
        }
    }

    /// The file most sources are read as.
    private static let file = "Sources/Lib/File.swift"

    /// Members that own a local type: records and key contexts.
    static let owners = [
        Owner(text: "func made() { BODY }", key: "Lib::Host::func made()"),
        Owner(text: "var made: Int { BODY; return 1 }", key: "Lib::Host::var made: Int { get }"),
        Owner(
            text: "static let made: Int = { BODY; return 1 }()",
            key: "Lib::<context> Lib::Host::static let made: Int = <initializer>"
        ),
        Owner(text: "private func made() { BODY }", key: "Lib::Host::func made() @ " + file)
    ]

    /// `Host` with `owner` declaring `body`.
    private static func source(_ owner: Owner, _ body: String) -> String {
        "struct Host { " + owner.text.replacingOccurrences(of: "BODY", with: body) + " }"
    }

    /// The local types' paths and files.
    private static func localKeys(_ analysis: ModuleAnalysis) -> [String] {
        analysis.types.map(\.key)
            .filter { $0.localTo != nil }
            .map { $0.path.joined(separator: ".") + ($0.file.map { " @ " + $0 } ?? "") }
            .sorted()
    }

    @Test("a private type in a local type has no file", arguments: owners, ["private", "fileprivate"])
    func privateNestedType(owner: Owner, modifier: String) {
        let body = "struct Inner { \(modifier) struct Deep { struct Deeper {}; let size = 1 } }"
        let analysis = Modules.analysis("Lib", [(Self.file, Self.source(owner, body))])

        #expect(Self.localKeys(analysis) == ["Inner", "Inner.Deep", "Inner.Deep.Deeper"])
        let locals = analysis.types.map(\.key).filter { $0.localTo != nil }
        #expect(locals.map(\.localTo?.description) == [owner.key, owner.key, owner.key])
    }

    @Test("references to a private type in a local type still resolve to it")
    func references() {
        let source = """
        struct Tally {}
        struct Host {
            func made() {
                struct Inner {
                    private struct Deep { let tally: Tally }
                    private let deep: Deep
                    private func use() -> Deep { deep }
                }
            }
        }
        """
        let analysis = Modules.analysis("Lib", [(Self.file, source)])
        let deep = analysis.types.map(\.key).first { $0.path == ["Inner", "Deep"] }

        #expect(deep != nil)
        #expect(Modules.record("use()", in: analysis)?.typeReferences.first?.target == deep)
        #expect(analysis.typeEdges.first { $0.target.path == ["Tally"] }?.source == deep)
    }

    @Test("two functions' private types of one name stay apart")
    func separateOwners() {
        let made = "func NAME() { struct Inner { private struct Deep {} } }"
        let members = ["one", "two"].map { made.replacingOccurrences(of: "NAME", with: $0) }.joined(separator: "\n")
        let analysis = Modules.analysis("Lib", [(Self.file, "struct Host {\n\(members)\n}")])
        let deep = analysis.types.map(\.key).filter { $0.path == ["Inner", "Deep"] }

        #expect(deep.compactMap { $0.localTo?.text }.sorted() == ["Host::func one()", "Host::func two()"])
    }

    @Test("private functions of one name in two files keep their private types apart")
    func separateFiles() {
        let source = "private func made() { struct Inner { private struct Deep {} } }"
        let files = ["Sources/Lib/One.swift", "Sources/Lib/Two.swift"]
        let analysis = Modules.analysis("Lib", files.map { ($0, source) })
        let deep = analysis.types.map(\.key).filter { $0.path == ["Inner", "Deep"] }

        #expect(deep.map(\.file) == [nil, nil])
        #expect(deep.compactMap { $0.localTo?.file }.sorted() == files)
    }

    @Test("`#if` variants of a type in a local type are one type, private or not")
    func conditionalVariants() {
        let source = """
        func made() {
            struct Inner {
                #if DEBUG
                private struct Deep { func one() {} }
                #else
                struct Deep { func two() {} }
                #endif
            }
        }
        """
        let analysis = Modules.analysis("Lib", [(Self.file, source)])
        let deep = analysis.types.filter { $0.key.path == ["Inner", "Deep"] }

        #expect(deep.map(\.sizes.nom) == [2])
    }

    @Test("a private type outside local types keeps its file")
    func notLocal() {
        let source = "struct Host { private struct Deep { struct Deeper {} }; func made() { struct Inner {} } }"
        let analysis = Modules.analysis("Lib", [(Self.file, source)])

        #expect(Modules.type("Host.Deep", in: analysis)?.key.file == Self.file)
        #expect(Modules.type("Host.Deep.Deeper", in: analysis)?.key.file == Self.file)
        #expect(Self.localKeys(analysis) == ["Inner"])
    }
}
