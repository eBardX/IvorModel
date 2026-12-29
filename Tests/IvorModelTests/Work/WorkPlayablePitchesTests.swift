// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkPlayablePitchesTests {
}

// MARK: -

extension WorkPlayablePitchesTests {
    @Test
    func pitches_keepsThoseInThePossibleRange() throws {
        let tuba = try #require(PlayabilityFixture.work(.standardScore([], TempoMap(), MeterTable(), KeyTable()),
                                                        defaultInstrumentID: PlayabilityFixture.tuba).instruments[PlayabilityFixture.tuba])

        //
        // The tuba sounds D1 to G4.
        //
        #expect(Work.pitches([Pitch.c5, .g4, .c4], playableOn: tuba, context: .default) == [.g4, .c4])
        #expect(Work.pitches([NoteNumber(25), NoteNumber(26), NoteNumber(68)], playableOn: tuba, context: .default) == [NoteNumber(26)])
    }

    @Test
    func pitches_noRanges_isNil() {
        #expect(Work.pitches([Pitch.c4], playableOn: .vanilla, context: .default) == nil)
    }

    @Test
    func pitches_noTuning_isNil() {
        let work = PlayabilityFixture.work(.standardScore([], TempoMap(), MeterTable(), KeyTable()),
                                           defaultInstrumentID: PlayabilityFixture.tuba)

        #expect(Work.pitches([Pitch.c4], playableOn: work.defaultInstrument, context: Work.ConvertContext()) == nil)
    }
}
