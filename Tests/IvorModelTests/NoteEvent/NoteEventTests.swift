// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct NoteEventTests {
}

// MARK: -

extension NoteEventTests {
    typealias NoteEventSB = NoteEvent<ScoreTime, Pitch> // SB: StandardScore
    typealias TiedPitchS  = NoteEventSB.TiedPitch

    @Test
    func comparable_differentPitchesOrdersByPitches() {
        let lower = NoteEventSB(tiedPitches: [TiedPitchS(pitch: .a4)],
                                duration: ScoreDuration(2))
        let higher = NoteEventSB(tiedPitches: [TiedPitchS(pitch: .e5)],
                                 duration: ScoreDuration("1/4"))

        #expect(lower < higher)
        #expect(!(higher < lower))
    }

    @Test
    func comparable_restPrecedesNote() {
        let rest = NoteEventSB(duration: ScoreDuration(4))
        let note = NoteEventSB(tiedPitches: [TiedPitchS(pitch: .a4)],
                               duration: ScoreDuration("1/4"))

        #expect(rest < note)
    }

    @Test
    func comparable_samePitchesOrdersByDuration() {
        let shorter = NoteEventSB(tiedPitches: [TiedPitchS(pitch: .a4)],
                                  duration: ScoreDuration("1/4"))
        let longer = NoteEventSB(tiedPitches: [TiedPitchS(pitch: .a4)],
                                 duration: ScoreDuration("1/2"))

        #expect(shorter < longer)
        #expect(!(longer < shorter))
    }

    @Test
    func init_chord() {
        let expectedTiedPitches = [TiedPitchS(pitch: .a4),
                                   TiedPitchS(pitch: .cSharp5),
                                   TiedPitchS(pitch: .e5)]
        let expectedDuration = ScoreDuration("3/2")
        let event = NoteEventSB(tiedPitches: expectedTiedPitches,
                                duration: expectedDuration)

        #expect(event.duration == expectedDuration)
        #expect(event.tiedPitches == expectedTiedPitches)
    }

    @Test
    func init_complex() {
        let expectedTiedPitches = [TiedPitchS(pitch: .a4,
                                              startsTie: true),
                                   TiedPitchS(pitch: .d5,
                                              startsTie: true,
                                              endsTie: true),
                                   TiedPitchS(pitch: .e5,
                                              endsTie: true),
                                   TiedPitchS(pitch: .g5)]
        let expectedDuration = ScoreDuration("1/2")
        let event = NoteEventSB(tiedPitches: expectedTiedPitches,
                                duration: expectedDuration)

        #expect(event.duration == expectedDuration)
        #expect(event.tiedPitches == expectedTiedPitches)
    }

    @Test
    func init_rest() {
        let expectedDuration = ScoreDuration(2)
        let event = NoteEventSB(duration: expectedDuration)

        #expect(event.duration == expectedDuration)
        #expect(event.tiedPitches.isEmpty)
    }

    @Test
    func init_single() {
        let expectedTiedPitches = [TiedPitchS(pitch: .a4)]
        let expectedDuration = ScoreDuration("1/4")
        let event = NoteEventSB(tiedPitches: expectedTiedPitches,
                                duration: expectedDuration)

        #expect(event.duration == expectedDuration)
        #expect(event.tiedPitches == expectedTiedPitches)
    }
}
