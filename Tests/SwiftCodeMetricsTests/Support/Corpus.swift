//
//  Corpus.swift
//  SwiftCodeMetricsTests
//
//  Real code from the repositories beside this one, read from their git
//  history at a fixed commit. New commits and uncommitted edits there can't
//  change a test's input (issue 15).
//

import Foundation
import SwiftCodeMetrics
import Testing

/// A directory of a sibling repository at a fixed commit.
struct Corpus: Sendable, CustomTestStringConvertible {
    /// The repository, relative to the home directory.
    let repository: String
    /// The full hash of the commit to read.
    let commit: String
    /// The directory, relative to the repository's root; `.` for all of it.
    let directory: String

    var testDescription: String {
        "\(repository)/\(directory) at \(commit)"
    }

    /// Whether this machine has the repository, with the commit.
    var isAvailable: Bool {
        (try? Self.git(["-C", root, "cat-file", "-e", "\(commit)^{commit}"])) != nil
    }

    private var root: String {
        FileManager.default.homeDirectoryForCurrentUser.path + "/" + repository
    }

    private static func git(_ arguments: [String]) throws {
        try run("/usr/bin/git", arguments)
    }

    /// Runs a tool, and throws when it fails. A git hook that runs the tests
    /// sets `GIT_DIR`, which would point git at this repository instead.
    private static func run(_ tool: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.environment = ProcessInfo.processInfo.environment.filter { $0.key.hasPrefix("GIT_") == false }
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw CorpusError(command: ([tool] + arguments).joined(separator: " "), status: process.terminationStatus)
        }
    }

    /// The module pass over the directory, as the module it's named after.
    func analysis() throws -> ModuleAnalysis {
        Modules.analysis(URL(fileURLWithPath: directory).lastPathComponent, try files())
    }

    /// The directory's Swift files, as path and source.
    func files() throws -> [(path: String, source: String)] {
        try withCheckout { Resolutions.files(under: $0) }
    }

    /// Calls `body` with the path of a temporary copy of the directory.
    func withCheckout<Result>(_ body: (String) throws -> Result) throws -> Result {
        let copy = FileManager.default.temporaryDirectory
            .appendingPathComponent("SwiftCodeMetricsCorpus-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: copy, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: copy) }

        let archive = copy.appendingPathComponent("corpus.tar").path
        try Self.git(["-C", root, "archive", "--format=tar", "--output", archive, commit, "--", directory])
        try Self.run("/usr/bin/tar", ["-xf", archive, "-C", copy.path])
        return try body(copy.appendingPathComponent(directory).standardizedFileURL.path)
    }
}
