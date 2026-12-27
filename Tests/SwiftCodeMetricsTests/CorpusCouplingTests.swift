//
//  CorpusCouplingTests.swift
//  SwiftCodeMetricsTests
//
//  Spec §16 v0.2 corpus checks: the function-level figures of §12.7 on the
//  real code they were hand-counted from. Each test is skipped when its
//  corpus is not on this machine (see `Corpus`).
//

import SwiftCodeMetrics
import Testing

@Suite("Corpus checks (Spec §12.7)")
struct CorpusCouplingTests {
    @Test("TCA SyncUpDetail.body: patterns excluded, implicit members and chains split", .needs(.syncUps))
    func syncUpDetail() throws {
        let analysis = try Corpus.syncUps.analysis()
        let body = try #require(analysis.functions.first { $0.key.description.contains("SyncUpDetail::var body") })

        #expect(body.fanOut?.fanOut == 8)
        #expect(body.fanOut?.fanOutImplicitMember == 6)
        #expect(Modules.keys(body, .implicitMember).map { $0.split(separator: "(").first ?? "" } == [
            "..alert", "..delegate", "..edit", "..run", "..send", "..startMeeting"
        ])
        #expect(Modules.keys(body, .chain) == ["chain.ifLet(_:action:)"])
    }

    @Test("SwiftProjectLint ContentView: decoratedMainStack's chains, and one singleton", .needs(.projectLintApp))
    func contentView() throws {
        let analysis = try Corpus.projectLintApp.analysis()
        let records = analysis.functions.filter { $0.key.description.contains("App::ContentView::") }
        let stack = try #require(records.first { $0.name == "decoratedMainStack.get" })

        #expect(stack.fanOut?.fanOut == 8)
        #expect(stack.fanOut?.fanOutChained == 7)
        #expect(records.flatMap { $0.commonCoupling?.singletons ?? [] } == ["RuleSelectionWindowController.shared"])
    }

    @Test(
        "swift-collections Heap.popMin: _HeapNode.root is a computed static, not a singleton",
        .needs(.heapModule)
    )
    func heapPopMin() throws {
        let analysis = try Corpus.heapModule.analysis()
        let popMin = try #require(
            analysis.functions.first { $0.key.description == "HeapModule::Heap::func popMin() -> Element?" }
        )

        #expect(popMin.commonCoupling?.singletonRefs == 0)
        #expect(popMin.commonCoupling?.statics.contains("_HeapNode.root") == true)
    }
}
