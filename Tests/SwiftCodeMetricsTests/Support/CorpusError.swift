//
//  CorpusError.swift
//  SwiftCodeMetricsTests
//
//  A corpus that couldn't be read.
//

/// A command that failed while a corpus was being read.
struct CorpusError: Error {
    let command: String
    let status: Int32
}
