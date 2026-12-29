// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

struct TemplateVocabularyTests {
}

// MARK: -

extension TemplateVocabularyTests {
    @Test
    func adding_firstFallsBackToOther() {
        let event = NoteEvent<ScoreTime, Pitch>(pitches: [.c4], duration: scoreDuration(1))
        let empty = Template.Vocabulary<ScoreTime, Pitch>()
        let other = Template.Vocabulary<ScoreTime, Pitch>(first: event)

        #expect(empty.adding(other).first == event)
    }

    @Test
    func adding_keepsOwnFirst() {
        let event1 = NoteEvent<ScoreTime, Pitch>(pitches: [.c4], duration: scoreDuration(1))
        let event2 = NoteEvent<ScoreTime, Pitch>(pitches: [.d4], duration: scoreDuration(1))
        let vocabulary1 = Template.Vocabulary<ScoreTime, Pitch>(first: event1)
        let vocabulary2 = Template.Vocabulary<ScoreTime, Pitch>(first: event2)

        #expect(vocabulary1.adding(vocabulary2).first == event1)
    }

    @Test
    func adding_sumsCountsAndMembers() {
        let vocabulary1 = Template.Vocabulary<ScoreTime, Pitch>(durations: [scoreDuration(1): 2],
                                                                pitches: [.c4: 1],
                                                                durationMembers: [scoreDuration(1): [scoreDuration(1): 2]],
                                                                pitchMembers: [.c4: [.c4: 1]])
        let vocabulary2 = Template.Vocabulary<ScoreTime, Pitch>(durations: [scoreDuration(1): 1, scoreDuration(2): 4],
                                                                pitches: [.c4: 3],
                                                                durationMembers: [scoreDuration(1): [scoreDuration(1): 1]],
                                                                pitchMembers: [.c4: [.b3: 3]])

        let result = vocabulary1.adding(vocabulary2)

        #expect(result.durations == [scoreDuration(1): 3, scoreDuration(2): 4])
        #expect(result.pitches == [.c4: 4])
        #expect(result.durationMembers == [scoreDuration(1): [scoreDuration(1): 3]])
        #expect(result.pitchMembers == [.c4: [.c4: 1, .b3: 3]])
    }

    @Test
    func codable() throws {
        let original = Template.Vocabulary<ScoreTime, Pitch>(durations: [scoreDuration(1): 2, scoreDuration(2): 1],
                                                             pitches: [.c4: 2, .e4: 1],
                                                             first: NoteEvent(pitches: [.c4], duration: scoreDuration(1)),
                                                             durationMembers: [scoreDuration(1): [scoreDuration(1): 2]],
                                                             pitchMembers: [.c4: [.c4: 1, .b3: 1]])
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Template.Vocabulary<ScoreTime, Pitch>.self,
                                               from: data)

        #expect(decoded == original)
    }

    @Test
    func commonestDuration_mostCommon() {
        let vocabulary = Template.Vocabulary<ScoreTime, Pitch>(durations: [scoreDuration(1): 2, scoreDuration(2): 5])

        #expect(vocabulary.commonestDuration == scoreDuration(2))
    }

    @Test
    func commonestDuration_tie_isShortest() {
        let vocabulary = Template.Vocabulary<ScoreTime, Pitch>(durations: [scoreDuration(1): 3, scoreDuration(2): 3])

        #expect(vocabulary.commonestDuration == scoreDuration(1))
    }

    @Test
    func commonestPitch_empty_isNil() {
        #expect(Template.Vocabulary<ScoreTime, Pitch>().commonestPitch == nil)
    }

    @Test
    func commonestPitch_tie_isLowest() {
        let vocabulary = Template.Vocabulary<ScoreTime, Pitch>(pitches: [.e4: 2, .c4: 2, .d4: 1])

        #expect(vocabulary.commonestPitch == .c4)
    }

    @Test
    func hashable() {
        let vocabularies: Set = [Template.Vocabulary<ScoreTime, Pitch>(),
                                 Template.Vocabulary<ScoreTime, Pitch>(),
                                 Template.Vocabulary<ScoreTime, Pitch>(pitches: [.c4: 1])]

        #expect(vocabularies.count == 2)
    }

    @Test
    func init_defaultsAreEmpty() {
        let vocabulary = Template.Vocabulary<ScoreTime, Pitch>()

        #expect(vocabulary.durationMembers.isEmpty)
        #expect(vocabulary.durations.isEmpty)
        #expect(vocabulary.first == nil)
        #expect(vocabulary.pitches.isEmpty)
        #expect(vocabulary.pitchMembers.isEmpty)
    }

    @Test
    func pitchRange_empty_isNil() {
        #expect(Template.Vocabulary<ScoreTime, Pitch>().pitchRange == nil)
    }

    @Test
    func pitchRange_spansLowestToHighest() {
        let vocabulary = Template.Vocabulary<ScoreTime, Pitch>(pitches: [.e4: 1, .c4: 3, .g4: 1])

        #expect(vocabulary.pitchRange == Pitch.c4...Pitch.g4)
    }

    @Test
    func removingValues_dropsWhatNoRemainingStateHas() {
        let first = NoteEvent<ScoreTime, Pitch>(pitches: [.a4], duration: scoreDuration(3))
        let vocabulary = Template.Vocabulary<ScoreTime, Pitch>(durations: [scoreDuration(1): 2, scoreDuration(3): 1],
                                                               pitches: [.a4: 1, .c4: 2],
                                                               first: first,
                                                               durationMembers: [scoreDuration(1): [scoreDuration(1): 2],
                                                                                 scoreDuration(3): [scoreDuration(3): 1]],
                                                               pitchMembers: [.a4: [.a4: 1], .c4: [.b3: 2]])
        let result = vocabulary.removingValues(of: [makeExactState(.a4, 3), makeExactState(.c4, 3)],
                                               notIn: [makeExactState(.c4, 1)])

        //
        // C4 stays, since a remaining state has it, and so does the first event.
        //
        #expect(result == Template.Vocabulary(durations: [scoreDuration(1): 2],
                                              pitches: [.c4: 2],
                                              first: first,
                                              durationMembers: [scoreDuration(1): [scoreDuration(1): 2]],
                                              pitchMembers: [.c4: [.b3: 2]]))
    }
}
