// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct TemplatePhraseLearnerTests {
}

// MARK: -

extension TemplatePhraseLearnerTests {
    @Test
    func learn_member_mapsToRepresentative() {
        let nearlyOne = scoreDuration(Number(numerator: 21, denominator: 20))
        let learner = Template.PhraseLearner<ScoreTime, Pitch>(analysisOptions: .init(maximumOrder: 1),
                                                               vocabulary: .init(durations: [scoreDuration(1): 2],
                                                                                 durationMembers: [scoreDuration(1): [scoreDuration(1): 1,
                                                                                                                      nearlyOne: 1]]),
                                                               grouping: { _ in [:] },
                                                               rounding: { $0 })

        let (noteEvents, _) = learner.learn([NoteEvent(pitches: [.c4], duration: nearlyOne)])

        #expect(noteEvents == [NoteEvent(pitches: [.c4], duration: scoreDuration(1))])
    }

    @Test
    func learn_noTolerance_keepsNoteEvents() {
        let phrase = [NoteEvent<ScoreTime, Pitch>(pitches: [.c4], duration: scoreDuration(1)),
                      NoteEvent(tiedPitches: [], duration: scoreDuration(2))]
        let learner = Template.PhraseLearner<ScoreTime, Pitch>(analysisOptions: .init(maximumOrder: 1),
                                                               vocabulary: .init(),
                                                               grouping: { _ in [:] },
                                                               rounding: { $0 })

        let (noteEvents, states) = learner.learn(phrase)

        #expect(noteEvents == phrase)
        #expect(states == makeExactStates(phrase))
    }

    @Test
    func learn_proportional_nearestRepresentativeWithinBand() throws {
        let nearlyOne = scoreDuration(Number(numerator: 21, denominator: 20))
        let learner = try Template.PhraseLearner<ScoreTime, Pitch>(analysisOptions: .init(maximumOrder: 1,
                                                                                          durations: .proportional(0.1)),
                                                                   vocabulary: .init(durations: [scoreDuration(1): 3, scoreDuration(2): 1]),
                                                                   grouping: Template.scoreGrouping(.proportional(0.1))) { $0 }

        let (noteEvents, _) = learner.learn([NoteEvent(pitches: [.c4], duration: nearlyOne)])

        #expect(noteEvents.map(\.duration) == [scoreDuration(1)])
    }

    @Test
    func learn_proportional_outsideBand_keepsDuration() throws {
        let learner = try Template.PhraseLearner<ScoreTime, Pitch>(analysisOptions: .init(maximumOrder: 1,
                                                                                          durations: .proportional(0.1)),
                                                                   vocabulary: .init(durations: [scoreDuration(1): 3, scoreDuration(2): 1]),
                                                                   grouping: Template.scoreGrouping(.proportional(0.1))) { $0 }

        let threeHalves = scoreDuration(Number(numerator: 3, denominator: 2))
        let (noteEvents, _) = learner.learn([NoteEvent(pitches: [.c4], duration: threeHalves)])

        #expect(noteEvents.map(\.duration) == [threeHalves])
    }

    @Test
    func learn_roundsPitches() {
        let learner = Template.PhraseLearner<ScoreTime, Pitch>(analysisOptions: .init(maximumOrder: 1),
                                                               vocabulary: .init(),
                                                               grouping: { _ in [:] },
                                                               rounding: { _ in .c4 })

        let (noteEvents, _) = learner.learn([NoteEvent(pitches: [.d4, .e4], duration: scoreDuration(1))])

        #expect(noteEvents == [NoteEvent(pitches: [.c4], duration: scoreDuration(1))])
    }

    @Test
    func learn_statesFollowRecipe() {
        let learner = Template.PhraseLearner<ScoreTime, Pitch>(analysisOptions: .init(maximumOrder: 1,
                                                                                      states: .init(pitch: .omitted,
                                                                                                    duration: .relative)),
                                                               vocabulary: .init(),
                                                               grouping: { _ in [:] },
                                                               rounding: { $0 })

        let (_, states) = learner.learn([NoteEvent(pitches: [.c4], duration: scoreDuration(1)),
                                         NoteEvent(pitches: [.d4], duration: scoreDuration(2))])

        #expect(states == [StandardScoreState(isRest: false, duration: .relative(1), pitches: nil),
                           StandardScoreState(isRest: false, duration: .relative(2), pitches: nil)])
    }
}
