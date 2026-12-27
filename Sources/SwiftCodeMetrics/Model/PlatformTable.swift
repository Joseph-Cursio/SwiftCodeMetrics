//
//  PlatformTable.swift
//  SwiftCodeMetrics
//
//  Names the standard library, Swift concurrency, string processing,
//  Dispatch, Foundation and XCTest declare (Spec §7.4). Generated from the
//  SDK by the PlatformTableGenerator target and bundled as a resource.
//

/// The platform type and free-function names.
public struct PlatformTable: Sendable, Codable, Hashable {
    // Not `Bundle.module`, which stops the process when the bundle is missing.
    // The tests can't catch that: their process always has the bundle.

    /// The table generated from the SDK this release was built with.
    ///
    /// It is read from the resource bundle
    /// `SwiftCodeMetrics_SwiftCodeMetrics.bundle`, which a command-line tool
    /// must ship beside its executable. Without the bundle this is an empty
    /// table whose `sdkVersion` is `missing`, and most platform names count
    /// as external.
    public static let bundled = PlatformTableLoader.table(in: PlatformTableLoader.directories)

    /// The SDK version the table came from, or `missing`; reported as
    /// `MetricsVersion.platformTable`.
    public var sdkVersion: String
    /// Type names: top-level names, and dotted paths for nested types (`String.Index`).
    public var types: Set<String>
    /// The protocols among `types`.
    public var protocols: Set<String>
    /// Top-level function names.
    public var freeFunctions: Set<String>
    /// XCTest type names, used only in files that import XCTest.
    public var xcTest: Set<String>
    /// XCTest function names, used only in files that import XCTest.
    public var xcTestFreeFunctions: Set<String>

    /// Creates a table.
    public init(
        sdkVersion: String,
        types: Set<String>,
        protocols: Set<String>,
        freeFunctions: Set<String>,
        xcTest: Set<String>,
        xcTestFreeFunctions: Set<String>
    ) {
        self.sdkVersion = sdkVersion
        self.types = types
        self.protocols = protocols
        self.freeFunctions = freeFunctions
        self.xcTest = xcTest
        self.xcTestFreeFunctions = xcTestFreeFunctions
    }

    /// Encodes every set as a sorted array, so the bundled file is stable.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(sdkVersion, forKey: .sdkVersion)
        try container.encode(types.sorted(), forKey: .types)
        try container.encode(protocols.sorted(), forKey: .protocols)
        try container.encode(freeFunctions.sorted(), forKey: .freeFunctions)
        try container.encode(xcTest.sorted(), forKey: .xcTest)
        try container.encode(xcTestFreeFunctions.sorted(), forKey: .xcTestFreeFunctions)
    }
}
