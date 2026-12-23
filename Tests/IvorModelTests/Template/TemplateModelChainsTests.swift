// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers

struct TemplateModelChainsTests {
}

// MARK: -

extension TemplateModelChainsTests {
    @Test
    func analysis_eachChainLearnsItsHalf() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.melodyWithRest))
        let durationStates = try sortedStandardScoreStates(of: template, .duration)
        let pitchStates = try sortedStandardScoreStates(of: template, .pitch)

        #expect(template.chainRoles == [.duration, .pitch])
        #expect(durationStates.allSatisfy { $0.pitches == nil && $0.duration != nil })
        #expect(durationStates.contains { $0.isRest })
        #expect(pitchStates.allSatisfy { !$0.isRest && $0.duration == nil && $0.pitches != nil })
        #expect(pitchStates.count == 4)
    }

    @Test
    func analysis_jointRecipe_hasOneChain() throws {
        let template = try Template.analyzeNoteEvents(in: makeStandardScoreWork(Fixtures.melodyWithRest),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(template.chainRoles == [.joint])
        #expect(template.metrics(for: .joint) != nil)
        #expect(template.metrics(for: .duration) == nil)
        #expect(template.metrics(for: .pitch) == nil)
    }

    @Test
    func analysis_pitchChain_ignoresRhythm() throws {
        let melody: [(Number, Number, Pitch)] = [(0, 1, .c4), (1, 1, .d4), (2, 1, .e4)]
        let rhythm: [(Number, Number, Pitch)] = [(0, 2, .c4), (2, 1, .d4), (3, Number(numerator: 1, denominator: 2), .e4)]

        let original = try analyzeSeparatedTemplate(makeStandardScoreWork(melody))
        let altered = try analyzeSeparatedTemplate(makeStandardScoreWork(rhythm))

        #expect(try sortedStandardScoreStates(of: original, .pitch) == sortedStandardScoreStates(of: altered, .pitch))
        #expect(try sortedStandardScoreStates(of: original, .duration) != sortedStandardScoreStates(of: altered, .duration))
    }

    @Test(arguments: [Template.AnalysisOptions.StateRecipe(pitch: .omitted,
                                                           duration: .absolute,
                                                           separatesPitchAndDuration: true),
                      Template.AnalysisOptions.StateRecipe(pitch: .absolute,
                                                           duration: .omitted,
                                                           separatesPitchAndDuration: true)])
    func analysis_separatingWithoutBothFeatures_throws(recipe: Template.AnalysisOptions.StateRecipe) {
        #expect(throws: Template.Error.invalidStateRecipe) {
            try Template.analyzeNoteEvents(in: makeStandardScoreWork([(0, 1, .c4)]),
                                           scope: .all,
                                           options: .init(maximumOrder: 1,
                                                          states: recipe),
                                           name: "Test")
        }
    }

    @Test
    func coding_generationOptions_roundTripWithAndWithoutPitchChain() throws {
        let plain = Template.GenerationOptions<ScoreTime, Pitch>(order: 2)
        let separate = Template.GenerationOptions<ScoreTime, Pitch>(order: 2,
                                                                    pitchChain: .init(order: 1,
                                                                                      mixing: .blend(with: 0, weight: 0.25),
                                                                                      contrast: 2))

        for options in [plain, separate] {
            let decoded = try JSONDecoder().decode(Template.GenerationOptions<ScoreTime, Pitch>.self,
                                                   from: JSONEncoder().encode(options))

            #expect(decoded == options)
        }
    }

    @Test
    func coding_separatedTemplate_roundTripsThroughProject() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.melodyWithRest),
                                                    pitch: .interval,
                                                    duration: .relative)
        var project = Project()

        project.updateTemplate(template)

        let loaded = try #require(Project.load(from: project.save()).fetchTemplate(template.templateID))

        #expect(loaded.analysisOptions == template.analysisOptions)
        #expect(loaded.chainRoles == [.duration, .pitch])
        #expect(try sortedStandardScoreStates(of: loaded, .duration) == sortedStandardScoreStates(of: template, .duration))
        #expect(try sortedStandardScoreStates(of: loaded, .pitch) == sortedStandardScoreStates(of: template, .pitch))
    }

    @Test
    func generation_constraintsFilterTheirOwnChain() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.risingScale))
        let allowed: Set<Pitch> = [.c4, .e4, .g4]

        let work = try template.generateWork(name: "G",
                                             partName: "Part",
                                             options: Template.GenerationOptions<ScoreTime, Pitch>(order: 0,
                                                                                                   length: .noteCount(30),
                                                                                                   stopsAtEnd: false,
                                                                                                   constraints: .init(allowedPitches: allowed,
                                                                                                                      maximumDuration: 1)),
                                             seed: 3)
        let notes = try standardScoreNoteTriples(of: work)

        #expect(notes.count == 30)
        #expect(notes.allSatisfy { allowed.contains($0.pitch) && $0.duration == 1 })
    }

    @Test
    func generation_durationChainEnd_stopsGeneration() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.risingScale))

        let work = try template.generateWork(name: "G",
                                             partName: "Part",
                                             options: Template.GenerationOptions<ScoreTime, Pitch>(order: 1,
                                                                                                   length: .noteCount(50),
                                                                                                   pitchChain: .init(order: 0)),
                                             seed: 5)

        #expect(try standardScoreNoteTriples(of: work).map(\.duration) == [1, 2, 3, 4, 5])
    }

    @Test
    func generation_jointTemplateWithPitchChain_throws() throws {
        let template = try Template.analyzeNoteEvents(in: makeStandardScoreWork(Fixtures.risingScale),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(throws: Template.Error.incompatibleOptions) {
            try template.generateWork(name: "G",
                                      partName: "Part",
                                      options: Template.GenerationOptions<ScoreTime, Pitch>(pitchChain: .init(order: 1)),
                                      seed: 1)
        }
    }

    @Test
    func generation_pitchChainEnd_stopsGeneration() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.risingScale))

        let work = try template.generateWork(name: "G",
                                             partName: "Part",
                                             options: Template.GenerationOptions<ScoreTime, Pitch>(order: 0,
                                                                                                   length: .noteCount(50),
                                                                                                   pitchChain: .init(order: 1)),
                                             seed: 5)

        #expect(try standardScoreNoteTriples(of: work).map(\.pitch) == [.c4, .d4, .e4, .f4, .g4])
    }

    @Test
    func generation_pitchChainLoops_restartsOnlyThePitchChain() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.risingScale))

        let work = try template.generateWork(name: "G",
                                             partName: "Part",
                                             options: Template.GenerationOptions<ScoreTime, Pitch>(order: 0,
                                                                                                   length: .noteCount(12),
                                                                                                   loops: true,
                                                                                                   pitchChain: .init(order: 1)),
                                             seed: 5)

        #expect(try standardScoreNoteTriples(of: work).map(\.pitch) == [.c4,
                                                                        .d4,
                                                                        .e4,
                                                                        .f4,
                                                                        .g4,
                                                                        .c4,
                                                                        .d4,
                                                                        .e4,
                                                                        .f4,
                                                                        .g4,
                                                                        .c4,
                                                                        .d4])
    }

    @Test
    func generation_pitchOrderAboveMaximum_throws() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.risingScale))

        #expect(throws: Template.Error.invalidOrder(1)) {
            try template.generateWork(name: "G",
                                      partName: "Part",
                                      options: Template.GenerationOptions<ScoreTime, Pitch>(pitchChain: .init(order: 2)),
                                      seed: 1)
        }
    }

    @Test
    func generation_rangeKeepsRelativePitchChainWithinSource() throws {
        //
        // Always rising: unchecked, a looped interval chain would climb out of sight.
        //
        let melody: [(Number, Number, Pitch)] = [(0, 1, .c4), (1, 1, .e4), (2, 1, .g4), (3, 1, .c5)]
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(melody),
                                                    pitch: .interval)

        let work = try template.generateWork(name: "G",
                                             partName: "Part",
                                             options: Template.GenerationOptions<ScoreTime, Pitch>(order: 0,
                                                                                                   length: .noteCount(40),
                                                                                                   stopsAtEnd: false),
                                             seed: 9)
        let pitches = try standardScoreNoteTriples(of: work).map(\.pitch)

        #expect(pitches.count == 40)
        #expect(pitches.allSatisfy { (Pitch.c4...Pitch.c5).contains($0) })
    }

    @Test(arguments: [(Template.AnalysisOptions.StateRecipe.PitchFeature.absolute,
                       Template.AnalysisOptions.StateRecipe.DurationFeature.absolute),
                      (.interval, .relative)])
    func generation_reproducesSource(pitch: Template.AnalysisOptions.StateRecipe.PitchFeature,
                                     duration: Template.AnalysisOptions.StateRecipe.DurationFeature) throws {
        //
        // Every pitch, interval, duration and ratio is different, so order 1 has one path in each
        // chain: the source itself, rest included.
        //
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.melodyWithRest),
                                                    pitch: pitch,
                                                    duration: duration)

        let work = try template.generateWork(name: "G",
                                             partName: "Part",
                                             options: Template.GenerationOptions<ScoreTime, Pitch>(length: .noteCount(20)),
                                             seed: 1)

        #expect(try standardScoreNoteTriples(of: work) == standardScoreNoteTriples(of: makeStandardScoreWork(Fixtures.melodyWithRest)))
    }

    @Test
    func generation_sameSeed_sameWork() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.melodyWithRest + [(9, 1, .c4), (10, 2, .e4)]))
        let options = Template.GenerationOptions<ScoreTime, Pitch>(order: 0,
                                                                   length: .noteCount(25),
                                                                   stopsAtEnd: false)

        let notes1 = try standardScoreNoteTriples(of: template.generateWork(name: "G", partName: "Part", options: options, seed: 7))
        let notes2 = try standardScoreNoteTriples(of: template.generateWork(name: "G", partName: "Part", options: options, seed: 7))

        #expect(notes1 == notes2)
        #expect(!notes1.isEmpty)
    }

    @Test
    func metrics_separatedTemplate_describesEachChain() throws {
        let template = try analyzeSeparatedTemplate(makeStandardScoreWork(Fixtures.melodyWithRest))

        let durationMetrics = try #require(template.metrics(for: .duration))
        let pitchMetrics = try #require(template.metrics(for: .pitch))

        #expect(template.metrics(for: .joint) == nil)
        #expect(durationMetrics.stateCount == 5)
        #expect(pitchMetrics.stateCount == 4)
        #expect(durationMetrics.order == 1)
        #expect(pitchMetrics.order == 1)
    }
}
