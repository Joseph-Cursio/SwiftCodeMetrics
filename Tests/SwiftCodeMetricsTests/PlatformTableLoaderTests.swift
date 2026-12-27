//
//  PlatformTableLoaderTests.swift
//  SwiftCodeMetricsTests
//
//  Finding the platform table's resource bundle, and the empty table used
//  when it is missing (Spec §7.4).
//

import Foundation
@testable import SwiftCodeMetrics
import Testing

@Suite("Platform table loading (Spec §7.4)")
struct PlatformTableLoaderTests {
    /// Where the table sits in the bundle: the native build system's flat
    /// layout, and Swift Build's and Xcode's.
    private static let layouts = ["", "Contents/Resources"]

    /// Runs `body` with an empty temporary directory, then removes it.
    private static func withDirectory(_ body: (URL) throws -> Void) throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PlatformTableLoaderTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try body(root)
    }

    /// Makes a directory in `root` whose resource bundle holds `contents` as its table.
    private static func directory(
        _ name: String,
        in root: URL,
        contents: Data,
        bundle: String = PlatformTableLoader.bundleNames[0],
        layout: String = ""
    ) throws -> URL {
        let directory = root.appendingPathComponent(name)
        let resources = directory
            .appendingPathComponent(bundle)
            .appendingPathComponent(layout)
        try FileManager.default.createDirectory(at: resources, withIntermediateDirectories: true)
        try contents.write(to: resources.appendingPathComponent("PlatformTable.json"))
        return directory
    }

    /// An encoded table with this version.
    private static func encoded(_ sdkVersion: String) throws -> Data {
        var table = PlatformTableLoader.missing
        table.sdkVersion = sdkVersion
        return try JSONEncoder().encode(table)
    }

    @Test("without the resource bundle the table is empty and its version is missing")
    func missingBundle() throws {
        try Self.withDirectory { root in
            let absent = root.appendingPathComponent("absent")
            let table = PlatformTableLoader.table(in: [root, absent])

            #expect(table.sdkVersion == "missing")
            #expect(table.types.isEmpty)
            #expect(table.freeFunctions.isEmpty)
        }
    }

    @Test(
        "the table is found under both bundle names, in both layouts",
        arguments: ["SwiftCodeMetrics_SwiftCodeMetrics.bundle", "SwiftCodeMetrics_SwiftCodeMetrics-tool.bundle"],
        layouts
    )
    func location(_ bundle: String, _ layout: String) throws {
        try Self.withDirectory { root in
            let directory = try Self.directory(
                "tool",
                in: root,
                contents: Self.encoded("1.0"),
                bundle: bundle,
                layout: layout
            )

            #expect(PlatformTableLoader.table(in: [directory]).sdkVersion == "1.0")
        }
    }

    @Test("directories without a table that decodes are passed over, and the first that has one wins")
    func order() throws {
        try Self.withDirectory { root in
            let broken = try Self.directory("broken", in: root, contents: Data("{".utf8))
            let first = try Self.directory("first", in: root, contents: Self.encoded("1.0"))
            let second = try Self.directory("second", in: root, contents: Self.encoded("2.0"))

            #expect(PlatformTableLoader.table(in: [root, broken, first, second]).sdkVersion == "1.0")
            #expect(PlatformTableLoader.table(in: [broken]).sdkVersion == "missing")
        }
    }

    @Test("a module is analysed with the missing table, its platform names external")
    func analysis() {
        let input = Modules.input("Lib", [("A.swift", "import Foundation\nfunc a(_ d: Date) {}")])
        let analysis = SwiftCodeMetrics.analyzeModule(input, platformTable: PlatformTableLoader.missing)
        let date = Modules.record("a(_:)", in: analysis)?.typeReferences.first { $0.spelling == "Date" }

        #expect(analysis.version.platformTable == "missing")
        #expect(date?.bucket == .external)
    }
}
