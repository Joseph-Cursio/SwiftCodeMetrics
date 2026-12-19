//
//  FileScopedTypesTests.swift
//  SwiftCodeMetricsTests
//
//  Which types and functions are keyed with their file (Spec §2.2): a type
//  local to a getter, a closure or a function body of a `private extension`
//  doesn't give the file to another type of its name in the same file.
//

import SwiftCodeMetrics
import SwiftParser
import SwiftSyntax
import Testing

@Suite("File-scoped types (Spec §2.2)")
struct FileScopedTypesTests {
    /// A member of a `private extension Host` that declares a local `Inner`.
    struct Member: Sendable, CustomTestStringConvertible {
        /// What holds the local type.
        let title: String
        /// The member.
        let text: String

        /// The title.
        var testDescription: String {
            title
        }
    }

    /// The file most sources are read as.
    private static let file = "Sources/Lib/File.swift"

    /// Members whose local type is in no code block.
    static let outsideCodeBlocks = [
        Member(title: "a short getter", text: "var made: Int { struct Inner {}; return 1 }"),
        Member(title: "a subscript's short getter", text: "subscript(at: Int) -> Int { struct Inner {}; return at }"),
        Member(title: "a closure", text: "static let made: Int = { struct Inner {}; return 1 }()"),
        Member(title: "a default argument's closure", text: "func made(_: () -> Void = { struct Inner {} }) {}"),
        Member(
            title: "an attribute argument's closure",
            text: "@Wrapped(make: { struct Inner {}; return 1 }) static var made: Int"
        )
    ]

    /// Members whose local type is in a code block.
    static let insideCodeBlocks = [
        Member(title: "a method", text: "func made() { struct Inner {} }"),
        Member(title: "a full getter", text: "var made: Int { get { struct Inner {}; return 1 } }"),
        Member(title: "an observer", text: "static var made = 1 { didSet { struct Inner {} } }")
    ]

    /// A `private extension Host` with `member` and a type `Hidden`, a
    /// `Host.Inner` that nothing makes private, and an extension of each.
    private static func source(_ member: Member) -> String {
        """
        struct Host {}
        private extension Host {
            \(member.text)
            struct Hidden {}
        }
        extension Host { struct Inner {} }
        extension Host.Inner { struct Deep {}; func open() {} }
        extension Host.Hidden { struct Deep {}; func closed() {} }
        """
    }

    @Test(
        "a local type gives no file to its namesake or to a type in the namesake's extension",
        arguments: outsideCodeBlocks + insideCodeBlocks
    )
    func typeKeys(member: Member) {
        let analysis = Modules.analysis("Lib", [(Self.file, Self.source(member))])
        let nested = analysis.types.filter { $0.key.localTo == nil }.map(\.key.description).sorted()

        #expect(nested == [
            "Lib.Host",
            "Lib.Host.Hidden @ " + Self.file,
            "Lib.Host.Hidden.Deep @ " + Self.file,
            "Lib.Host.Inner",
            "Lib.Host.Inner.Deep"
        ])
        #expect(analysis.types.filter { $0.key.localTo != nil }.map(\.key.path) == [["Inner"]])
    }

    @Test(
        "a function in the namesake's extension has no file in its key, and one in a private type's has",
        arguments: outsideCodeBlocks + insideCodeBlocks
    )
    func functionKeys(member: Member) {
        let analysis = Modules.analysis("Lib", [(Self.file, Self.source(member))])

        #expect(Modules.record("open()", in: analysis)?.key.description == "Lib::Host.Inner::func open()")
        #expect(
            Modules.record("closed()", in: analysis)?.key.description
                == "Lib::Host.Hidden::func closed() @ " + Self.file
        )
    }

    @Test("a private type keeps its file beside a local type of its name", arguments: outsideCodeBlocks)
    func privateNamesake(member: Member) {
        let source = """
        struct Host {}
        private extension Host { \(member.text) }
        extension Host { private struct Inner {} }
        extension Host.Inner { struct Deep {}; func open() {} }
        """
        let analysis = Modules.analysis("Lib", [(Self.file, source)])

        #expect(Modules.type("Host.Inner", in: analysis)?.key.file == Self.file)
        #expect(Modules.type("Host.Inner.Deep", in: analysis)?.key.file == Self.file)
        #expect(Modules.record("open()", in: analysis)?.key.file == Self.file)
    }

    @Test("another file reaches a type in the namesake's extension", arguments: outsideCodeBlocks + insideCodeBlocks)
    func otherFiles(member: Member) {
        let analysis = Modules.analysis("Lib", [
            (Self.file, Self.source(member)),
            ("Sources/Lib/Other.swift", """
            struct User { let deep: Host.Inner.Deep }
            extension Host.Inner.Deep { func run() {} }
            """)
        ])
        let deep = Modules.type("Host.Inner.Deep", in: analysis)

        #expect(deep?.extensions.count == 1)
        #expect(deep?.sizes.nom == 1)
        #expect(analysis.unresolvedExtensions.isEmpty)
        #expect(Modules.targets(of: Modules.type("User", in: analysis), in: analysis) == ["Host.Inner.Deep"])
    }

    @Test("a type two files declare under `#if` in the namesake's extension is one type", arguments: outsideCodeBlocks)
    func conditionalDeclarations(member: Member) {
        let analysis = Modules.analysis("Lib", [
            (Self.file, """
            struct Host { struct Inner {} }
            private extension Host { \(member.text) }
            #if DEBUG
            extension Host.Inner { struct Deep {} }
            #endif
            """),
            ("Sources/Lib/Other.swift", """
            #if !DEBUG
            extension Host.Inner { struct Deep {} }
            #endif
            """)
        ])
        let nested = analysis.types.filter { $0.key.localTo == nil }.map(\.key.description).sorted()

        #expect(nested == ["Lib.Host", "Lib.Host.Inner", "Lib.Host.Inner.Deep"])
    }

    @Test("the declaration form gives the same keys", arguments: outsideCodeBlocks + insideCodeBlocks)
    func declarationForm(member: Member) {
        let tree = Parser.parse(source: Self.source(member))
        let extensions = tree.statements.compactMap { $0.item.as(ExtensionDeclSyntax.self) }
        let functions = extensions.suffix(2).flatMap { node in
            node.memberBlock.members.compactMap { $0.decl.as(FunctionDeclSyntax.self) }
        }
        let keys = functions.flatMap { function in
            SwiftCodeMetrics.functionMetrics(of: function, module: "Lib", file: Self.file).functions.map(\.key)
        }

        #expect(keys.map(\.description) == [
            "Lib::Host.Inner::func open()",
            "Lib::Host.Hidden::func closed() @ " + Self.file
        ])
    }
}
