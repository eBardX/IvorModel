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
        let range = beatTime(0)...beatTime(1)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: range) == Work.Scope.Criteria(timeRange: range))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: range) != Work.Scope.Criteria(timeRange: range,
                                                                                              timeMatch: .sounding))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(1)...beats(2)) != Work.Scope.Criteria())
    }

    @Test
    func hashable() {
        let criteria: Set<Work.Scope.Criteria<BeatTime, Pitch>> = [Work.Scope.Criteria(pitchRange: Pitch.c4...Pitch.c5),
                                                                   Work.Scope.Criteria(pitchRange: Pitch.c4...Pitch.c5),
                                                                   Work.Scope.Criteria(pitchRange: Pitch.c4...Pitch.c5,
                                                                                       pitchMatch: .start)]

        #expect(criteria.count == 2)
    }

    @Test
    func init_defaults() {
        let criteria = Work.Scope.Criteria<BeatTime, Pitch>()

        #expect(criteria.durationRange == nil)
        #expect(criteria.timeRange == nil)
        #expect(criteria.timeMatch == .attack)
        #expect(criteria.pitchRange == nil)
        #expect(criteria.pitchMatch == .either)
    }

    @Test
    func matches_attack() throws {
        let note = try makeStandardBeatNote(attack: 1, duration: 2)
        let criteria = Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(1)...beatTime(1))

        #expect(criteria.matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(2)...beatTime(4)).matches(note))
    }

    @Test
    func matches_contained() throws {
        let note = try makeStandardBeatNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(1)...beatTime(3), timeMatch: .contained).matches(note))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(0)...beatTime(4), timeMatch: .contained).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(2)...beatTime(4), timeMatch: .contained).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(0)...beatTime(2), timeMatch: .contained).matches(note))
    }

    @Test
    func matches_duration() throws {
        let note = try makeStandardBeatNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(2)...beats(2)).matches(note))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(1)...beats(2)).matches(note))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(2)...beats(3)).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(0)...beats(1)).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(3)...beats(4)).matches(note))
    }

    @Test
    func matches_durationNarrowsTimeAndPitch() throws {
        let note = try makeStandardBeatNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(1)...beatTime(1),
                                                     durationRange: beats(2)...beats(2),
                                                     pitchRange: Pitch.c4...Pitch.c4).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(1)...beatTime(1),
                                                      durationRange: beats(1)...beats(1),
                                                      pitchRange: Pitch.c4...Pitch.c4).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(2)...beatTime(2),
                                                      durationRange: beats(2)...beats(2)).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(durationRange: beats(2)...beats(2),
                                                      pitchRange: Pitch.d4...Pitch.d4).matches(note))
    }

    @Test
    func matches_noCriteria_matchesEveryNote() throws {
        #expect(try Work.Scope.Criteria<BeatTime, Pitch>().matches(makeStandardBeatNote(attack: 5, duration: 1)))
    }

    @Test
    func matches_pitchEither() throws {
        let glide = try makeStandardBeatNote(attack: 0, duration: 1, startPitch: .c4, endPitch: .g4)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.g4...Pitch.g4).matches(glide))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4).matches(glide))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.d4...Pitch.f4).matches(glide))
    }

    @Test
    func matches_pitchEnd() throws {
        let glide = try makeStandardBeatNote(attack: 0, duration: 1, startPitch: .c4, endPitch: .g4)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.g4...Pitch.g4, pitchMatch: .end).matches(glide))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4, pitchMatch: .end).matches(glide))
    }

    @Test
    func matches_pitchStart() throws {
        let glide = try makeStandardBeatNote(attack: 0, duration: 1, startPitch: .c4, endPitch: .g4)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4, pitchMatch: .start).matches(glide))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(pitchRange: Pitch.g4...Pitch.g4, pitchMatch: .start).matches(glide))
    }

    @Test
    func matches_sounding() throws {
        let note = try makeStandardBeatNote(attack: 1, duration: 2)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(2)...beatTime(4), timeMatch: .sounding).matches(note))
        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(3)...beatTime(4), timeMatch: .sounding).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(4)...beatTime(5), timeMatch: .sounding).matches(note))
    }

    @Test
    func matches_timeAndPitchMustBothMatch() throws {
        let note = try makeStandardBeatNote(attack: 1, duration: 1)

        #expect(Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(1)...beatTime(1),
                                                     pitchRange: Pitch.c4...Pitch.c4).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(1)...beatTime(1),
                                                      pitchRange: Pitch.d4...Pitch.d4).matches(note))
        #expect(!Work.Scope.Criteria<BeatTime, Pitch>(timeRange: beatTime(2)...beatTime(2),
                                                      pitchRange: Pitch.c4...Pitch.c4).matches(note))
    }
}
