//
//  Corpus+Pinned.swift
//  SwiftCodeMetricsTests
//
//  The commits the corpus tests read. The hand-counted ones are how the
//  repositories stood on 2026-11-17, when Spec §12.7 was counted: a
//  count has to be made again by hand before its commit moves. The others
//  only need to be large, and can move to a newer commit at any time.
//

extension Corpus {
    // MARK: Hand-counted (Spec §12.7)

    static let syncUps = Self(
        repository: "GitHub_projects/swift-composable-architecture",
        commit: "bb175b544d019c7f23a2e41ae29d8c70592aeb58",
        directory: "Examples/SyncUps/SyncUps"
    )
    static let projectLintApp = Self(
        repository: "xcode_projects/SwiftProjectLint",
        commit: "05c3f945b5504d296b881ed7502187b5c42c292c",
        directory: "Sources/App"
    )
    static let nioPosix = Self(
        repository: "GitHub_projects/swift-nio",
        commit: "d09ffc8ad6437bc278897279e33150d8e39ee3d5",
        directory: "Sources/NIOPosix"
    )
    static let nioCore = Self(
        repository: nioPosix.repository,
        commit: nioPosix.commit,
        directory: "Sources/NIOCore"
    )
    static let statsCore = Self(
        repository: "xcode_projects/SwiftStats",
        commit: "158dfa70fe508804ebdf81a481dd4259a3a891a1",
        directory: "Sources/SwiftStatsCore"
    )
    static let heapModule = Self(
        repository: "GitHub_projects/swift-collections",
        commit: "98ef3c98609a1e31b7e157b5b619579001a789d6",
        directory: "Sources/HeapModule"
    )
    static let grdb = Self(
        repository: "GitHub_projects/GRDB.swift",
        commit: "0d8cf958b4b66a0473ec6e6986eb9da462171da9",
        directory: "GRDB"
    )

    // MARK: Large code bases

    static let allStats = Self(
        repository: statsCore.repository,
        commit: "490ea1f10c425dfd3e6e9979b23e6deff8eb34d8",
        directory: "Sources"
    )
    static let allProjectLint = Self(
        repository: projectLintApp.repository,
        commit: "fb320544191f8e18cd852b0196c5f292b3075c80",
        directory: "."
    )
    static let allCollections = Self(
        repository: heapModule.repository,
        commit: "1fafba0208bc3daf47ecd707fc41d2f40c4337e7",
        directory: "Sources"
    )
}
