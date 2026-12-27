//
//  ModulePassTests.swift
//  SwiftCodeMetricsTests
//
//  Spec §16 v0.2: the platform table's classifications, the module pass
//  over cached file passes, and the module pass's speed.
//

import Foundation
import SwiftCodeMetrics
import SwiftParser
import Testing

@Suite("Module pass (Spec §7, §16)")
struct ModulePassTests {
    /// The most work the pass over swift-collections may do, in billions of
    /// instructions (Spec §16, issue 19). In a release build it executes 24
    /// in 1.6 s of processor time, so 30 is 2 s. A debug build executes 124;
    /// its limit only leaves room for small changes. A new compiler or
    /// swift-syntax version can move the counts: measure them again then.
    #if DEBUG
    private static let workLimit = 140.0
    #else
    private static let workLimit = 30.0
    #endif

    @Test("the bundled platform table classifies the names §16 lists")
    func platformTable() {
        let table = PlatformTable.bundled

        #expect(table.sdkVersion == "27.2")
        for name in ["JSONDecoder", "DispatchQueue", "Decimal", "TimeInterval"] {
            #expect(table.types.contains(name), "\(name)")
        }
        #expect(table.freeFunctions.contains("NSDecimalRound"))
        #expect(table.freeFunctions.contains("NSLog"))
        #expect(table.freeFunctions.contains("XCTAssertEqual") == false)
        #expect(table.xcTestFreeFunctions.contains("XCTAssertEqual"))
    }

    @Test("XCTAssertEqual is a platform free function only in files that import XCTest")
    func xcTestScope() {
        let analysis = Modules.analysis("Tests", [
            ("A.swift", "import XCTest\nfunc a() { XCTAssertEqual(1, 1) }"),
            (
                "B.swift",
                "import Foundation\nfunc b() { XCTAssertEqual(1, 1); NSLog(\"x\"); "
                    + "_ = DispatchQueue(label: \"q\") }"
            )
        ])

        #expect(Modules.headline(Modules.record("a()", in: analysis)) == ["free.XCTAssertEqual(_:_:)"])
        #expect(Modules.headline(Modules.record("b()", in: analysis)) == [
            "DispatchQueue.init(label:)", "XCTAssertEqual.init(_:_:)", "free.NSLog(_:)"
        ])
        #expect(analysis.version.platformTable == "27.2")
        #expect(analysis.version.couplingDefinition == "coupling-4")
    }

    @Test("functions, statics and globals the module declares win over the platform table")
    func moduleShadowsPlatform() {
        let analysis = Modules.analysis("Lib", [
            (
                "A.swift",
                "struct Date { static let zero = Date() }\nfunc print(_ x: Any) {}\n"
                    + "func use() { print(Date.zero); _ = Date() }"
            )
        ])
        let use = Modules.record("use()", in: analysis)

        #expect(Modules.headline(use) == ["Date.init()", "free.print(_:)"])
        #expect(use?.typeReferences.first?.bucket == .module)
        #expect(use?.commonCoupling?.statics == ["Date.zero"])
        #expect(use?.commonCoupling?.singletons.isEmpty == true)
    }

    @Test("closure parameters are counted through module typealiases")
    func closureParameters() {
        let analysis = Modules.analysis("Lib", [
            ("A.swift", """
            typealias Handler = (Int) -> Void
            func run(_ a: Handler, _ b: @escaping () -> Void, _ c: (() -> Void)?, \
            _ d: inout Int, _ e: Int = 0, _ f: Int...) {}
            """)
        ])
        let counts = Modules.record("run(_:_:_:_:_:_:)", in: analysis)?.parameters

        #expect(counts?.parameterCount == 6)
        #expect(counts?.defaultedParameterCount == 1)
        #expect(counts?.variadicParameterCount == 1)
        #expect(counts?.inoutParameterCount == 1)
        #expect(counts?.closureParameterCount == 3)
        #expect(counts?.escapingClosureParameterCount == 2)
    }

    @Test("the module pass over decoded file passes equals the module pass over trees")
    func caching() throws {
        let sources = CouplingSources.shop + CouplingSources.app.map { ($0.path, $0.source) }
        let input = Modules.input("App", sources)
        let direct = SwiftCodeMetrics.analyzeModule(input)
        let decoded = try input.files.map { file in
            let pass = SwiftCodeMetrics.analyzeFile(file, module: "App")
            return try JSONDecoder().decode(FileAnalysis.self, from: JSONEncoder().encode(pass))
        }
        let cached = SwiftCodeMetrics.analyzeModule(name: "App", isTest: false, files: decoded)

        #expect(cached == direct)
        #expect(direct.functions.allSatisfy { $0.couplingStatus != .needsModulePass })
    }

    @Test(
        "the module pass over swift-collections stays within its instruction limit",
        .needs(.allCollections),
        .enabled(if: InstructionCount.isAvailable, "needs a machine that counts instructions")
    )
    func speed() async {
        // In a process of its own, so the tests running beside it aren't
        // counted. An error thrown there would show only as a failed exit.
        await #expect(processExitsWith: .success) {
            do {
                let inputs = try Corpus.allCollections.withCheckout { root in
                    try FileManager.default.contentsOfDirectory(atPath: root).sorted().map { target in
                        Modules.input(target, Resolutions.files(under: root + "/" + target))
                    }
                }
                let work = InstructionCount.billions {
                    for input in inputs {
                        _ = SwiftCodeMetrics.analyzeModule(input)
                    }
                }

                #expect(work > 1, "\(work) billion instructions: nothing was analysed")
                #expect(work < Self.workLimit, "\(work) billion instructions")
            } catch {
                Issue.record(error)
            }
        }
    }
}
