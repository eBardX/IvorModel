// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// Harp harmonics in a rendered work, at ♩ = 60, so a whole note is 4 seconds. Times are in whole
// notes.
struct WorkHarpHarmonicsTests {
}

// MARK: -

extension WorkHarpHarmonicsTests {
    @Test(arguments: [TimeBasis.score, .wall], [PitchNotation.absolute, .keyboard])
    func convertedWork_soundsItsHarmonicsAsTheOriginalDoes(timeBasis: TimeBasis,
                                                           pitchNotation: PitchNotation) throws {
        let options = RenderingOptions(soundsHarpHarmonics: true)
        let written = try harpWork([harmonicNote(0, .c4), WrittenNote(1, frac(1, 4), .d4)])
        let converted = try #require(try written.convert(timeBasis: timeBasis, pitchNotation: pitchNotation))
        let sounding = try converted.rendered(options: options).work
        let raised = try written.rendered(options: options).work
        let expected = try #require(try raised.convert(timeBasis: timeBasis, pitchNotation: pitchNotation))

        #expect(pitchTexts(sounding) != pitchTexts(converted))
        #expect(pitchTexts(sounding) == pitchTexts(expected))
    }

    @Test
    func harmonic_endsAtItsStringOrItsSoundingPitch() throws {
        let sameString = try harmonicRingingReleases([harmonicNote(0, .c4), WrittenNote(frac(1, 2), frac(1, 4), .c4)])
        let sameSound = try harmonicRingingReleases([harmonicNote(0, .c4), WrittenNote(frac(1, 2), frac(1, 4), .c5)])
        let neither = try harmonicRingingReleases([WrittenNote(0, frac(1, 4), .c4), harmonicNote(frac(1, 2), .c3)])

        #expect(sameString[.c5] == [frac(1, 2)])
        #expect(sameSound[.c5]?.first == frac(1, 2))
        #expect(neither[.c4]?.contains(frac(1, 2)) == true)
    }

    @Test
    func harmonic_ringsAsLongAsItsString() throws {
        //
        // C4 rings for 4 seconds, and C5, a string of a higher register, for only 2.
        //
        #expect(try harmonicRingingReleases([harmonicNote(0, .c4)]) == [.c5: [1]])
        #expect(try harmonicRingingReleases([WrittenNote(0, frac(1, 4), .c5)]) == [.c5: [frac(1, 2)]])
    }

    @Test
    func harmonic_soundsAnOctaveUp_onlyIfAsked() throws {
        let work = try harpWork([harmonicNote(0, .c4), WrittenNote(1, frac(1, 4), .d4)])

        #expect(try firstStrandPitches(of: work.rendered().work) == [.c4, .d4])
        #expect(try firstStrandPitches(of: work.rendered(options: RenderingOptions(soundsHarpHarmonics: true)).work) == [.c5, .d4])
    }

    @Test
    func noteOfAnotherInstrument_soundsAsWritten() throws {
        let work = try renderingWork([renderingPart([harmonicNote(0, .c4)])])

        #expect(try firstStrandPitches(of: work.rendered(options: RenderingOptions(soundsHarpHarmonics: true)).work) == [.c4])
    }

    @Test
    func tremolo_repeatsTheHarmonic() throws {
        let strokes = try #require(TremoloStrokes(uintValue: 1))
        let tremolo = try ScoreNotes.Ornamentation(ornament: ornament(.tremolo(.measured(strokes)), .repeat))
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4, extras: Extras(elements: [.harmonic]), tremolo)])
        let sounding = try firstStrandPitches(of: work.rendered(options: RenderingOptions(soundsHarpHarmonics: true)).work)

        #expect(sounding.count > 1)
        #expect(sounding.allSatisfy { $0 == .c5 })
    }

    @Test
    func wallWork_soundsItsHarmonics() throws {
        let written = try #require(harpWork([harmonicNote(0, .c4), quarterNote(1, .d4)]).warped())
        let sounding = try written.rendered(options: RenderingOptions(soundsHarpHarmonics: true)).work

        #expect(try standardWallPitches(of: sounding) == [.c5, .d4])
    }
}
