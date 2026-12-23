// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers

//
// Long rests, both ways: split at in analysis, so that a template never learns them, and ruled
// out in generation by the longest-rest constraint.
//
struct TemplateAnalysisOptionsRestSplitTests {
}

// MARK: -

extension TemplateAnalysisOptionsRestSplitTests {
    @Test
    func analyze_noSplit_learnsEveryRest() throws {
        let template = try analyzeRestSplitTune(restSplit: nil)

        #expect(try beginCount(of: template, .joint) == 1)
        #expect(try standardScoreVocabulary(of: template).durations[scoreDuration(4)] != nil)
        #expect(template.analysisSummary.sequenceCount == 1)
    }

    @Test
    func analyze_split_restExactlyAtMinimumSplits() throws {
        let template = try analyzeRestSplitTune(restSplit: .score(scoreDuration(4)))

        #expect(try beginCount(of: template, .joint) == 2)
    }

    @Test
    func analyze_split_separatedChains_splitBoth() throws {
        let template = try analyzeRestSplitTune(restSplit: .score(scoreDuration(2)),
                                                states: .init(separatesPitchAndDuration: true))

        #expect(try beginCount(of: template, .duration) == 2)
        #expect(try beginCount(of: template, .pitch) == 2)
    }

    @Test
    func analyze_split_startsNewSequenceAndDropsLongRest() throws {
        let template = try analyzeRestSplitTune(restSplit: .score(scoreDuration(2)))
        let vocabulary = try standardScoreVocabulary(of: template)

        #expect(try beginCount(of: template, .joint) == 2)
        #expect(try endCount(of: template, .joint) == 2)
        #expect(template.analysisSummary.sequenceCount == 2)
        #expect(template.analysisOptions.restSplit == .score(scoreDuration(2)))

        //
        // The long rest is never learned; the short one and the long note still are.
        //
        #expect(vocabulary.durations[scoreDuration(4)] == 1)
        #expect(vocabulary.durations[scoreDuration(1)] == 5)
        #expect(try !hasJointState(in: template) { $0.isRest && $0.duration == .absolute(scoreDuration(4)) })
        #expect(try hasJointState(in: template) { $0.isRest && $0.duration == .absolute(scoreDuration(1)) })
    }

    @Test
    func analyze_split_withRetrograde_splitsEachVariant() throws {
        let template = try analyzeRestSplitTune(restSplit: .score(scoreDuration(2)),
                                                variants: .init(retrogrades: true))

        #expect(template.analysisSummary.sequenceCount == 4)
        #expect(try beginCount(of: template, .joint) == 4)
    }

    @Test
    func analyze_wallSplitOnScoreWork_throws() throws {
        // swiftlint:disable:next force_unwrapping
        let split = Template.AnalysisOptions.RestSplit.wall(WallDuration(uintValue: 1_000_000)!)

        #expect(throws: Template.Error.incompatibleOptions) {
            try analyzeRestSplitTune(restSplit: split)
        }
    }

    @Test
    func analyze_zeroSplit_throws() throws {
        #expect(throws: Template.Error.invalidTolerance) {
            try analyzeRestSplitTune(restSplit: .score(.zero))
        }
    }

    @Test
    func analyze_zeroWallSplit_throws() {
        #expect(throws: Template.Error.invalidTolerance) {
            try Template.analyzeNoteEvents(in: makeC4WallWork([(0, 500)]),
                                           scope: .all,
                                           options: Template.AnalysisOptions(maximumOrder: 1, restSplit: .wall(.zero)),
                                           name: "Zero")
        }
    }

    @Test
    func constraints_maximumRestDuration_leavesNotesAlone() {
        let constraints = Template.GenerationOptions<ScoreTime, Pitch>.Constraints(maximumRestDuration: scoreDuration(2))

        #expect(!constraints.isEmpty)
        #expect(constraints.allows(NoteEvent(tiedPitches: [], duration: scoreDuration(2))))
        #expect(!constraints.allows(NoteEvent(tiedPitches: [], duration: scoreDuration(4))))
        #expect(constraints.allows(NoteEvent(tiedPitches: [.init(pitch: .g4)], duration: scoreDuration(4))))
    }

    @Test
    func generate_maximumRestDuration_neverChoosesLongRest() throws {
        let template = try analyzeRestSplitTune(restSplit: nil)
        let constraints = Template.GenerationOptions<ScoreTime, Pitch>.Constraints(maximumRestDuration: scoreDuration(2))
        var sawShortRest = false

        for seed in UInt64(0)..<10 {
            let work = try template.generateWork(name: "G",
                                                 partName: "Part",
                                                 options: .init(order: 1,
                                                                length: .noteCount(30),
                                                                stopsAtEnd: false,
                                                                backsOff: true,
                                                                constraints: constraints),
                                                 seed: seed)

            guard case let .standardScore(parts, _, _, _) = work.content.cases
            else { Issue.record("not standard score"); return }

            let events = try #require(parts.first).strands[0].noteTable.extractNoteEvents()

            #expect(!events.isEmpty)
            #expect(events.allSatisfy { constraints.allows($0) })

            sawShortRest = sawShortRest || events.contains { $0.tiedPitches.isEmpty }
        }

        #expect(sawShortRest)
    }

    @Test
    func restSplit_codable_roundTrip() throws {
        let options = Template.AnalysisOptions(maximumOrder: 2,
                                               restSplit: .score(scoreDuration(2)))
        let decoded = try JSONDecoder().decode(Template.AnalysisOptions.self,
                                               from: JSONEncoder().encode(options))

        #expect(decoded == options)
    }

    @Test
    func sequenceCount_countsEachVariantsSplits() throws {
        let split = Template.AnalysisOptions.RestSplit.score(scoreDuration(2))

        #expect(try Template.sequenceCount(in: makeRestSplitTune(), scope: .all, options: .init(maximumOrder: 1)) == 1)
        #expect(try Template.sequenceCount(in: makeRestSplitTune(), scope: .all, options: .init(maximumOrder: 1, restSplit: split)) == 2)
        #expect(try Template.sequenceCount(in: makeRestSplitTune(),
                                           scope: .all,
                                           options: .init(maximumOrder: 1,
                                                          variants: .init(retrogrades: true),
                                                          restSplit: split)) == 4)
    }

    @Test
    func sequenceCount_invalidOptions_throw() {
        #expect(throws: Template.Error.invalidTolerance) {
            try Template.sequenceCount(in: makeRestSplitTune(), scope: .all, options: .init(maximumOrder: 1, restSplit: .score(.zero)))
        }

        let partID = PartID()

        #expect(throws: Template.Error.partNotFound(partID)) {
            try Template.sequenceCount(in: makeRestSplitTune(), scope: Work.Scope(parts: [partID]), options: .init(maximumOrder: 1))
        }
    }

    @Test
    func sequenceCount_matchesAnalysisWithoutMerges() throws {
        let options = Template.AnalysisOptions(maximumOrder: 2,
                                               variants: .init(retrogrades: true),
                                               restSplit: .score(scoreDuration(2)))
        let summary = try Template.analyzeNoteEvents(in: makeRestSplitTune(), scope: .all, options: options, name: "Test").analysisSummary

        #expect(summary.mergedCount == 0)
        #expect(try Template.sequenceCount(in: makeRestSplitTune(), scope: .all, options: options) == summary.sequenceCount)
    }

    @Test
    func sequenceCount_timeScaling_changesWhichRestsSplit() throws {
        //
        // Halved, the four-beat rest lasts two beats — still long enough at two, not at three.
        //
        let variants = Template.AnalysisOptions.Variants(timeFactors: [Number(numerator: 1, denominator: 2)])

        #expect(try Template.sequenceCount(in: makeRestSplitTune(),
                                           scope: .all,
                                           options: .init(maximumOrder: 1,
                                                          variants: variants,
                                                          restSplit: .score(scoreDuration(2)))) == 4)
        #expect(try Template.sequenceCount(in: makeRestSplitTune(),
                                           scope: .all,
                                           options: .init(maximumOrder: 1,
                                                          variants: variants,
                                                          restSplit: .score(scoreDuration(3)))) == 3)
    }
}
