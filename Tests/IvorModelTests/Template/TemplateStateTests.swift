// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

struct TemplateStateTests {
}

// MARK: -

extension TemplateStateTests {
    @Test
    func absoluteDuration_onlyWhenRecordedAsItIs() {
        #expect(makeExactState(.c4, 2).absoluteDuration == scoreDuration(2))
        #expect(StandardScoreState(isRest: false, duration: .relative(2), pitches: nil).absoluteDuration == nil)
        #expect(StandardScoreState(isRest: true, duration: nil, pitches: nil).absoluteDuration == nil)
    }

    @Test
    func absolutePitches_onlyWhenRecordedAsTheyAre() {
        let relative = StandardScoreState(isRest: false,
                                          duration: nil,
                                          pitches: .interval(bass: DirectedInterval(interval: .major2, direction: .ascending),
                                                             shape: []))

        #expect(makeExactState(.c4).absolutePitches == [.c4])
        #expect(relative.absolutePitches.isEmpty)
        #expect(StandardScoreState(isRest: true, duration: nil, pitches: nil).absolutePitches.isEmpty)
    }

    @Test
    func codable() throws {
        let original = StandardScoreState(isRest: false,
                                          duration: .absolute(scoreDuration(1)),
                                          pitches: .absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)]))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StandardScoreState.self,
                                               from: data)

        #expect(decoded == original)
    }

    @Test
    func comparable_byDurationThenPitches() {
        let shortC = StandardScoreState(isRest: false,
                                        duration: .absolute(scoreDuration(1)),
                                        pitches: .absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)]))
        let shortD = StandardScoreState(isRest: false,
                                        duration: .absolute(scoreDuration(1)),
                                        pitches: .absolute([Template.Tone(value: .d4, startsTie: false, endsTie: false)]))
        let longC = StandardScoreState(isRest: false,
                                       duration: .absolute(scoreDuration(2)),
                                       pitches: .absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)]))

        #expect(shortC < shortD)
        #expect(shortD < longC)
    }

    @Test
    func comparable_missingValuesFirst() {
        let noDuration = StandardScoreState(isRest: false, duration: nil, pitches: nil)
        let withDuration = StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: nil)
        let withPitches = StandardScoreState(isRest: false, duration: nil, pitches: .absolute([]))

        #expect(noDuration < withDuration)
        #expect(noDuration < withPitches)
        #expect(!(withDuration < noDuration))
    }

    @Test
    func comparable_soundingBeforeRest() {
        let sounding = StandardScoreState(isRest: false, duration: .absolute(scoreDuration(8)), pitches: nil)
        let rest = StandardScoreState(isRest: true, duration: .absolute(scoreDuration(1)), pitches: nil)

        #expect(sounding < rest)
        #expect(!(rest < sounding))
    }

    @Test
    func durationHalf_dropsPitches() {
        let state = StandardScoreState(isRest: false,
                                       duration: .absolute(scoreDuration(1)),
                                       pitches: .absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)]))

        #expect(state.durationHalf == StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: nil))
    }

    @Test
    func hashable() {
        let states: Set = [StandardScoreState(isRest: true, duration: .absolute(scoreDuration(1)), pitches: nil),
                           StandardScoreState(isRest: true, duration: .absolute(scoreDuration(1)), pitches: nil),
                           StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: nil)]

        #expect(states.count == 2)
    }

    @Test
    func init_storesValues() {
        let pitches = StandardScoreState.PitchValue.absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)])
        let state = StandardScoreState(isRest: false, duration: .relative(2), pitches: pitches)

        #expect(state.duration == .relative(2))
        #expect(!state.isRest)
        #expect(state.pitches == pitches)
    }

    @Test
    func initHalves_rest_ignoresPitchHalf() {
        let durationHalf = StandardScoreState(isRest: true, duration: .absolute(scoreDuration(1)), pitches: nil)
        let pitchHalf = StandardScoreState(isRest: false, duration: nil, pitches: .absolute([]))

        let state = StandardScoreState(durationHalf: durationHalf, pitchHalf: pitchHalf)

        #expect(state == durationHalf)
    }

    @Test
    func initHalves_sounding_joinsHalves() {
        let pitches = StandardScoreState.PitchValue.absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)])
        let durationHalf = StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: nil)
        let pitchHalf = StandardScoreState(isRest: false, duration: nil, pitches: pitches)

        let state = StandardScoreState(durationHalf: durationHalf, pitchHalf: pitchHalf)

        #expect(state == StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: pitches))
    }

    @Test
    func initHalves_withoutPitchHalf_hasNoPitches() {
        let durationHalf = StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: nil)

        #expect(StandardScoreState(durationHalf: durationHalf, pitchHalf: nil).pitches == nil)
    }

    @Test
    func pitchHalf_dropsDurationAndRest() {
        let pitches = StandardScoreState.PitchValue.absolute([Template.Tone(value: .c4, startsTie: false, endsTie: false)])
        let state = StandardScoreState(isRest: false, duration: .absolute(scoreDuration(1)), pitches: pitches)

        #expect(state.pitchHalf == StandardScoreState(isRest: false, duration: nil, pitches: pitches))
    }
}
