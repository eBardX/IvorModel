// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers

struct TemplatePruneTests {
}

// MARK: -

extension TemplatePruneTests {
    @Test
    func pruning_everyContentKind_recordsIt() throws {
        let works = try [WorkGoldenFixture.absoluteScoreWork(),
                         WorkGoldenFixture.absoluteWallWork(),
                         WorkGoldenFixture.keyboardScoreWork(),
                         WorkGoldenFixture.keyboardWallWork(),
                         WorkGoldenFixture.standardScoreWork(),
                         WorkGoldenFixture.standardWallWork()]

        for work in works {
            let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 2, name: "Whole")
            let pruned = try template.pruning(name: "Pruned")

            #expect(pruned.pitchNotation == template.pitchNotation)
            #expect(pruned.timeBasis == template.timeBasis)
            #expect(pruned.maximumOrder == 2)
        }
    }

    @Test
    func pruning_invalid_throws() throws {
        let template = try analyzeAddingTemplate(tune)

        #expect(throws: Template.Error.invalidPruning) { try template.pruning(minimumCount: 1, name: "P") }
        #expect(throws: Template.Error.invalidPruning) { try template.pruning(lowestOrder: 0, name: "P") }
        #expect(throws: Template.Error.invalidPruning) { try template.pruningPreview(minimumCount: 1) }
    }

    @Test
    func pruning_keepsTheOriginalAndItsRecords() throws {
        var template = try analyzeAddingTemplate(tune)
        let before = try standardScoreTransitions(of: template, .joint)

        template.isLocked = true

        let pruned = try template.pruning(name: " Pruned\n Tune ")

        #expect(try standardScoreTransitions(of: template, .joint) == before)
        #expect(pruned.name == "Pruned Tune")
        #expect(pruned.templateID != template.templateID)
        #expect(!pruned.isLocked)
        #expect(pruned.sources == template.sources)
        #expect(pruned.sourceContext == template.sourceContext)
        #expect(pruned.analysisOptions == template.analysisOptions)
        #expect(pruned.analysisSummary == template.analysisSummary)
        #expect(try standardScoreVocabulary(of: pruned) == standardScoreVocabulary(of: template))
    }

    @Test
    func pruning_lowestOrder1_keepsTheBeginningAndTheEnd() throws {
        let template = try analyzeAddingTemplate(tune)
        let pruned = try template.pruning(minimumCount: 100, lowestOrder: 1, name: "Pruned")
        let kept = try transitions(of: pruned, .joint).filter { $0.source.order > 0 }

        #expect(kept.count == 2)
        #expect(kept.allSatisfy { $0.source == .begin || $0.target == .end })
    }

    @Test
    func pruning_removesOnlyRareTransitionsAtHigherOrders() throws {
        let template = try analyzeAddingTemplate(tune)
        let pruned = try template.pruning(name: "Pruned")
        let before = try transitions(of: template, .joint)
        let after = try transitions(of: pruned, .joint)

        #expect(before.contains { $0.source.order < 2 && $0.weight == 1 })
        #expect(after.count == before.filter { $0.source.order < 2 || $0.weight >= 2 }.count)
        #expect(after.allSatisfy { $0.source.order < 2 || $0.weight >= 2 })
        #expect(after.count < before.count)
        #expect(try derivations(of: pruned) == [.init(kind: .pruned(minimumCount: 2, lowestOrder: 2),
                                                      transitionCount: before.count - after.count,
                                                      sourceCount: 1)])
    }

    @Test
    func pruning_separatedTemplate_prunesBothChains() throws {
        let template = try analyzeAddingTemplate(tune, states: .init(separatesPitchAndDuration: true))
        let pruned = try template.pruning(name: "Pruned")

        for role in [Template.ChainRole.duration, .pitch] {
            let before = try transitions(of: template, role)
            let after = try transitions(of: pruned, role)

            #expect(after.count == before.filter { $0.source.order < 2 || $0.weight >= 2 }.count)
            #expect(after.count < before.count)
        }
    }

    @Test
    func pruning_thenAdding_keepsWhatWasAdded() throws {
        let template = try analyzeAddingTemplate(tune)
        let pruned = try template.pruning(name: "Pruned")
        let added = try pruned.adding(.all, of: makeNamedStandardScoreWork("Other", Fixtures.threeNoteMelody), name: "Added")

        #expect(try derivations(of: added) == derivations(of: pruned))
        #expect(try derivations(of: added).map(\.sourceCount) == [1])
        #expect(added.sources.count == 2)
        #expect(try transitions(of: added, .joint).contains { $0.source.order == 2 && $0.weight == 1 })
    }

    @Test
    func pruning_twice_recordsBoth() throws {
        let pruned = try analyzeAddingTemplate(tune)
            .pruning(name: "Once")
            .pruning(minimumCount: 3, name: "Twice")
        let decoded = try JSONDecoder().decode(Template.self, from: JSONEncoder().encode(pruned))

        #expect(try derivations(of: pruned).map(\.kind) == [.pruned(minimumCount: 2, lowestOrder: 2),
                                                            .pruned(minimumCount: 3, lowestOrder: 2)])
        #expect(try derivations(of: decoded) == derivations(of: pruned))
    }

    @Test
    func pruningPreview_matchesPruning() throws {
        for separates in [false, true] {
            let template = try analyzeAddingTemplate(tune, states: .init(separatesPitchAndDuration: separates))

            for (count, order) in [(2, 2), (3, 1), (2, 5)] {
                let preview = try template.pruningPreview(minimumCount: count, lowestOrder: order)
                let pruned = try template.pruning(minimumCount: count, lowestOrder: order, name: "Pruned")
                let kept = try template.chainRoles.reduce(0) { try $0 + transitions(of: pruned, $1).count }

                #expect(preview.keptCount == kept)
                #expect(try preview.prunedCount == derivations(of: pruned)[0].transitionCount)
                #expect(preview.orderCounts.map(\.order) == [0, 1, 2])
                #expect(preview.orderCounts[0].prunedCount == 0)
            }
        }
    }

    // MARK: Private Instance Properties

    private var tune: Work {
        makeNamedStandardScoreWork("Tune", Fixtures.seedMelody)
    }
}
