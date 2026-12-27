//
//  CorpusTypeTests.swift
//  SwiftCodeMetricsTests
//
//  Spec §16 v0.3 corpus checks: the "Part B" column of §12.7 for all seven
//  types, on the code they were hand-counted from. Each test is skipped
//  when its corpus is not on this machine (see `Corpus`).
//

import SwiftCodeMetrics
import Testing

@Suite("Corpus checks: types (Spec §12.7)")
struct CorpusTypeTests {
    @Test(
        "TCA SyncUpDetail: macro, Ce to SyncUpForm.State, ceFamily 2, unresolved extension",
        .needs(.syncUps)
    )
    func syncUpDetail() throws {
        let analysis = try Corpus.syncUps.analysis()
        let detail = try #require(Modules.type("SyncUpDetail", in: analysis))
        let destination = try #require(Modules.type("SyncUpDetail.Destination", in: analysis))

        #expect(detail.sizes.noa == 3)
        #expect(detail.sizes.nom == 1)
        #expect(detail.cohesion.nullReason == .fewerThanTwoMembers)
        #expect(detail.hasKnownAttachedMacro)
        #expect(Modules.targets(of: detail, in: analysis) == ["SyncUpForm.State"])
        #expect(Modules.targets(of: destination, in: analysis) == ["SyncUpForm"])
        #expect(analysis.typeEdges.first { $0.source == destination.key }?.kinds == [.casePayload])
        #expect(detail.coupling.ceFamily == 2)
        #expect(analysis.unresolvedExtensions.map(\.extendedType).contains("SyncUpDetail.Destination.State"))
    }

    @Test("SwiftProjectLint ContentView: LCOM4 1, Ce 11 = ceView 7 + ceConcrete 4", .needs(.projectLintApp))
    func contentView() throws {
        let analysis = try Corpus.projectLintApp.analysis()
        let view = try #require(Modules.type("ContentView", in: analysis))

        #expect(view.sizes.noa == 2)
        #expect(view.sizes.nom == 9)
        #expect(view.cohesion.nodeCount == 8)
        #expect(view.cohesion.lcom4 == 1)
        #expect(view.cohesion.isolatedMembers.isEmpty)
        #expect(view.coupling.ceTotal == 11)
        #expect(view.coupling.ceView == 7)
        #expect(view.coupling.ceConcrete == 4)
        let concrete = analysis.typeEdges.filter { $0.source == view.key && $0.targetClass == .concrete }
        #expect(Set(concrete.map { $0.target.path.joined(separator: ".") }) == [
            "ContentViewModel", "RuleSelectionConfig", "RuleSelectionWindowController", "SystemComponents"
        ])
    }

    @Test("swift-nio ServerSocketChannel: superclass attributes give LCOM4 1, 10 isolated", .needs(.nioPosix))
    func serverSocketChannel() throws {
        let analysis = try Corpus.nioPosix.analysis()
        let channel = try #require(Modules.type("ServerSocketChannel", in: analysis))

        #expect(channel.superclass?.path == ["BaseSocketChannel"])
        #expect(channel.sizes.noa == 2)
        #expect(channel.cohesion.attributeCount > channel.sizes.noa)
        #expect(channel.cohesion.lcom4 == 1)
        #expect(channel.cohesion.isolatedMembers.count == 10)
        #expect(channel.cohesion.components.first?.attributes.contains("socket") == true)
    }

    @Test("SwiftStats FunctionCollector: LCOM4 1, two isolated, Ce 14 with 3 namespaces", .needs(.statsCore))
    func functionCollector() throws {
        let analysis = try Corpus.statsCore.analysis()
        let collector = try #require(Modules.type("FunctionCollector", in: analysis))

        #expect(collector.sizes.noa == 8)
        #expect(collector.sizes.nom == 55)
        #expect(collector.cohesion.nodeCount == 46)
        #expect(collector.cohesion.lcom4 == 1)
        #expect(collector.cohesion.isolatedMembers.map(Modules.memberName) == [
            "func visit(_: MacroExpansionExprSyntax) -> SyntaxVisitorContinueKind",
            "func visit(_: MacroExpansionDeclSyntax) -> SyntaxVisitorContinueKind"
        ])
        #expect(collector.coupling.ceTotal == 14)
        #expect(collector.coupling.ceConcrete == 11)
        #expect(collector.coupling.ceNamespace == 3)
        let namespaces = analysis.typeEdges.filter { $0.source == collector.key && $0.targetClass == .namespace }
        #expect(Set(namespaces.map { $0.target.path.joined(separator: ".") }) == [
            "BodyHash", "CanonicalText", "DeclarationRenderer"
        ])
    }

    @Test("swift-collections Heap: NOM 27 with #if variants merged, Ce 1", .needs(.heapModule))
    func heapType() throws {
        let analysis = try Corpus.heapModule.analysis()
        let type = try #require(Modules.type("Heap", in: analysis))

        #expect(type.sizes.noa == 1)
        #expect(type.sizes.nom == 27)
        #expect(type.sizes.instanceMembers == 25)
        #expect(type.sizes.initialisers == 4)
        #expect(type.sizes.staticMembers == 2)
        #expect(type.cohesion.lcom4 == 1)
        #expect(Modules.targets(of: type, in: analysis) == ["_HeapNode"])
    }

    @Test("swift-nio MarkedCircularBuffer: Ce 2 to a type and its nested Index", .needs(.nioCore))
    func markedCircularBuffer() throws {
        let analysis = try Corpus.nioCore.analysis()
        let buffer = try #require(Modules.type("MarkedCircularBuffer", in: analysis))

        #expect(buffer.sizes.noa == 2)
        #expect(buffer.sizes.nom == 21)
        #expect(buffer.cohesion.nodeCount == 19)
        #expect(buffer.cohesion.lcom4 == 1)
        #expect(Modules.targets(of: buffer, in: analysis).sorted() == ["CircularBuffer", "CircularBuffer.Index"])
        #expect(buffer.coupling.ceConcrete == 2)
        #expect(buffer.coupling.ceFamily == 1)
        #expect(buffer.cohesion.unresolvedMemberRefs == ["formIndex"])
    }

    @Test("GRDB DispatchQueueActor: nonisolated unownedExecutor stays a node", .needs(.grdb))
    func dispatchQueueActor() throws {
        let analysis = try Corpus.grdb.analysis()
        let actor = try #require(Modules.type("DispatchQueueActor", in: analysis))

        #expect(actor.cohesion.nodeCount == 2)
        #expect(actor.cohesion.lcom4 == 1)
        #expect(actor.cohesion.isolatedMembers.map(Modules.memberName).first?.hasPrefix("func execute") == true)
    }
}
