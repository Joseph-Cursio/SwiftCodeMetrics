//
//  PlatformTableLoader.swift
//  SwiftCodeMetrics
//
//  Finds the platform table's resource bundle without `Bundle.module`
//  (Spec §7.4). SwiftPM's generated accessor calls `fatalError` when the
//  bundle is missing, which would stop a tool copied without it.
//

import Foundation

/// Finds and decodes the bundled platform table.
enum PlatformTableLoader {
    /// A class of this library's, naming the image it is linked into.
    private final class Anchor: Sendable {
        deinit {
            // Nothing to release.
        }
    }

    /// The resource bundle SwiftPM builds for this target, and the name the
    /// native build system gives it for a tool that a package plugin runs.
    static let bundleNames = [
        "SwiftCodeMetrics_SwiftCodeMetrics.bundle",
        "SwiftCodeMetrics_SwiftCodeMetrics-tool.bundle"
    ]

    /// The table used when none is found. It knows no platform names.
    static let missing = PlatformTable(
        sdkVersion: "missing",
        types: [],
        protocols: [],
        freeFunctions: [],
        xcTest: [],
        xcTestFreeFunctions: []
    )

    /// The directories that can hold the bundle: those the accessor of
    /// SwiftPM's default build system tries, then the products folder around
    /// a test bundle. The native build system's accessor also tries its
    /// absolute build path, left out because it exists only on the machine
    /// that built the tool.
    static var directories: [URL] {
        let anchor = Bundle(for: Anchor.self)
        var candidates = [Bundle.main.resourceURL, anchor.resourceURL, Bundle.main.bundleURL].compactMap(\.self)

        #if DEBUG
        // Xcode sets this for processes such as SwiftUI previews.
        let environment = ProcessInfo.processInfo.environment
        if let path = environment["PACKAGE_RESOURCE_BUNDLE_PATH"] ?? environment["PACKAGE_RESOURCE_BUNDLE_URL"] {
            candidates.insert(URL(fileURLWithPath: path), at: 0)
        }
        #endif
        // The native build system puts the resource bundle beside the test
        // bundle, not inside it.
        if anchor.bundleURL.pathExtension == "xctest" {
            candidates.append(anchor.bundleURL.deletingLastPathComponent())
        }
        return candidates
    }

    /// The first table that decodes from a resource bundle in `directories`,
    /// or `missing`.
    static func table(in directories: [URL]) -> PlatformTable {
        let bundles = directories.flatMap { directory in
            bundleNames.map { directory.appendingPathComponent($0) }
        }
        for location in bundles {
            guard let bundle = Bundle(url: location),
                  let url = bundle.url(forResource: "PlatformTable", withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let table = try? JSONDecoder().decode(PlatformTable.self, from: data) else {
                continue
            }
            return table
        }
        return missing
    }
}
