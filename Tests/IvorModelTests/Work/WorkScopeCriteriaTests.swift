// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkScopeCriteriaTests {
}

// MARK: -

extension WorkScopeCriteriaTests {
    @Test
    func equality() {
        let range = scoreTime(0)...scoreTime(1)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: range) == Work.Scope.Criteria(timeRange: range))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: range) != Work.Scope.Criteria(timeRange: range,
                                                                                               timeMatch: .sounding))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(1)...scoreDuration(2)) != Work.Scope.Criteria())
    }

    @Test
    func hashable() {
        let criteria: Set<Work.Scope.Criteria<ScoreTime, Pitch>> = [Work.Scope.Criteria(pitchRange: Pitch.c4...Pitch.c5),
                                                                    Work.Scope.Criteria(pitchRange: Pitch.c4...Pitch.c5),
                                                                    Work.Scope.Criteria(pitchRange: Pitch.c4...Pitch.c5,
                                                                                        pitchMatch: .start)]

        #expect(criteria.count == 2)
    }

    @Test
    func init_defaults() {
        let criteria = Work.Scope.Criteria<ScoreTime, Pitch>()

        #expect(criteria.durationRange == nil)
        #expect(criteria.marking == nil)
        #expect(criteria.timeRange == nil)
        #expect(criteria.timeMatch == .attack)
        #expect(criteria.pitchRange == nil)
        #expect(criteria.pitchMatch == .either)
    }

    @Test
    func matches_attack() throws {
        let note = try makeStandardScoreNote(attack: 1, duration: 2)
        let criteria = Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(1)...scoreTime(1))

        #expect(criteria.matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(2)...scoreTime(4)).matches(note))
    }

    @Test
    func matches_contained() throws {
        let note = try makeStandardScoreNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(1)...scoreTime(3), timeMatch: .contained).matches(note))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(0)...scoreTime(4), timeMatch: .contained).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(2)...scoreTime(4), timeMatch: .contained).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(0)...scoreTime(2), timeMatch: .contained).matches(note))
    }

    @Test
    func matches_duration() throws {
        let note = try makeStandardScoreNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(2)...scoreDuration(2)).matches(note))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(1)...scoreDuration(2)).matches(note))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(2)...scoreDuration(3)).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(0)...scoreDuration(1)).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(3)...scoreDuration(4)).matches(note))
    }

    @Test
    func matches_durationNarrowsTimeAndPitch() throws {
        let note = try makeStandardScoreNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(1)...scoreTime(1),
                                                      durationRange: scoreDuration(2)...scoreDuration(2),
                                                      pitchRange: Pitch.c4...Pitch.c4).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(1)...scoreTime(1),
                                                       durationRange: scoreDuration(1)...scoreDuration(1),
                                                       pitchRange: Pitch.c4...Pitch.c4).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(2)...scoreTime(2),
                                                       durationRange: scoreDuration(2)...scoreDuration(2)).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(durationRange: scoreDuration(2)...scoreDuration(2),
                                                       pitchRange: Pitch.d4...Pitch.d4).matches(note))
    }

    @Test
    func matches_markingWithTheRanges() throws {
        let trill = try #require(ScoreNotes.Ornament(sign: .trill, partner: .step(.above, written: nil)))
        let part = try renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(ornament: trill)),
                                      WrittenNote(frac(1, 4), frac(1, 4), .c4),
                                      WrittenNote(frac(1, 2), frac(1, 4), .c5, ScoreNotes.Ornamentation(ornament: trill))])
        let trills = Work.Scope.Criteria<ScoreTime, Pitch>(marking: .trill)
        let lowTrills = Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.c3...Pitch.b4, marking: .trill)

        #expect(part.strands[0].noteTable.map(trills.matches) == [true, false, true])
        #expect(part.strands[0].noteTable.map(lowTrills.matches) == [true, false, false])
    }

    @Test
    func matches_noCriteria_matchesEveryNote() throws {
        #expect(try Work.Scope.Criteria<ScoreTime, Pitch>().matches(makeStandardScoreNote(attack: 5, duration: 1)))
    }

    @Test
    func matches_pitchEither() throws {
        let glide = try makeStandardScoreNote(attack: 0, duration: 1, startPitch: .c4, endPitch: .g4)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.g4...Pitch.g4).matches(glide))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4).matches(glide))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.d4...Pitch.f4).matches(glide))
    }

    @Test
    func matches_pitchEnd() throws {
        let glide = try makeStandardScoreNote(attack: 0, duration: 1, startPitch: .c4, endPitch: .g4)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.g4...Pitch.g4, pitchMatch: .end).matches(glide))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4, pitchMatch: .end).matches(glide))
    }

    @Test
    func matches_pitchStart() throws {
        let glide = try makeStandardScoreNote(attack: 0, duration: 1, startPitch: .c4, endPitch: .g4)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4, pitchMatch: .start).matches(glide))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.g4...Pitch.g4, pitchMatch: .start).matches(glide))
    }

    @Test
    func matches_sounding() throws {
        let note = try makeStandardScoreNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(2)...scoreTime(4), timeMatch: .sounding).matches(note))
        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(3)...scoreTime(4), timeMatch: .sounding).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(4)...scoreTime(5), timeMatch: .sounding).matches(note))
    }

    @Test
    func matches_timeAndPitchMustBothMatch() throws {
        let note = try makeStandardScoreNote(attack: 1, duration: 1)

        #expect(Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(1)...scoreTime(1),
                                                      pitchRange: Pitch.c4...Pitch.c4).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(1)...scoreTime(1),
                                                       pitchRange: Pitch.d4...Pitch.d4).matches(note))
        #expect(!Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(2)...scoreTime(2),
                                                       pitchRange: Pitch.c4...Pitch.c4).matches(note))
    }
}
