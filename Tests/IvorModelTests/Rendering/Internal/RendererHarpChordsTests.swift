// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// At ♩ = 60, a whole note is 4 seconds. Times are in whole notes.
struct RendererHarpChordsTests {
}

// MARK: -

extension RendererHarpChordsTests {
    @Test
    func rollHarpChords_flatByTheRules() throws {
        let rules = InterpretationRules(arpeggio: ArpeggioRules(harpChords: .flat))

        #expect(try rolledHarpChordStarts([chordNotes([.c4, .e4, .g4])], rules: rules) == [.c4: 0, .e4: 0, .g4: 0])
    }

    @Test
    func rollHarpChords_ignoresTheRulesForMarkedRolls() throws {
        let rules = InterpretationRules(arpeggio: ArpeggioRules(direction: .down,
                                                                anchor: .lastOnBeat,
                                                                spread: .total(proportion(1, 1))))

        #expect(try rolledHarpChordStarts([chordNotes([.c4, .e4, .g4])], rules: rules) == rolledHarpChordStarts([chordNotes([.c4, .e4, .g4])]))
    }

    @Test
    func rollHarpChords_rollsUpFromTheBeat_aQuarterOfAMarkedRoll() throws {
        //
        // At most 15 milliseconds a note, which on a long chord is 3/800 of a whole note; on a
        // short one, a quarter of its length shared among its notes.
        //
        let long = try rolledHarpChordStarts([chordNotes([.g4, .c4, .e4])])

        #expect(long[.c4] == 0)
        #expect(isClose(long[.e4] ?? 0, frac(3, 800)))
        #expect(isClose(long[.g4] ?? 0, frac(3, 400)))
        #expect(try rolledHarpChordStarts([chordNotes([.c4, .e4, .g4], duration: frac(3, 256))]) == [.c4: 0, .e4: frac(1, 1_024), .g4: frac(1, 512)])
    }

    @Test
    func rollHarpChords_spreadFromTheRules() throws {
        let rules = InterpretationRules(arpeggio: ArpeggioRules(harpChords: .lightlyRolled(.total(proportion(1, 4)))))

        #expect(try rolledHarpChordStarts([chordNotes([.c4, .e4, .g4])], rules: rules) == [.c4: 0, .e4: frac(1, 32), .g4: frac(1, 16)])
    }

    @Test
    func rollHarpChords_strandsRollTogether_andAUnisonStartsOnce() throws {
        let rules = InterpretationRules(arpeggio: ArpeggioRules(harpChords: .lightlyRolled(.total(proportion(1, 4)))))
        let part = try renderingStrandedPart([chordNotes([.g4, .e4]), chordNotes([.e4, .c4])])
        var renderer = makeRenderer([part],
                                    rules: rules,
                                    harpNoteIDs: allNoteIDs(of: part))

        renderer.rollHarpChords()

        for (source, start) in zip(renderer.sources, renderer.starts) {
            #expect(start == [.c4: 0, .e4: frac(1, 32), .g4: frac(1, 16)][source.startPitch])
        }

        #expect(renderer.ends == [frac(1, 4), frac(1, 4), frac(1, 4), frac(1, 4)])
    }

    @Test
    func rollHarpChords_twoPitchesAreNoChord() throws {
        #expect(try rolledHarpChordStarts([chordNotes([.c4, .e4])]) == [.c4: 0, .e4: 0])
    }

    @Test
    func rollHarpChords_underABracket_isLeftAlone() throws {
        let notes = [WrittenNote(0, frac(1, 4), .c4, extras: Extras().settingNonArpeggioGroup(1)),
                     WrittenNote(0, frac(1, 4), .e4, extras: Extras().settingNonArpeggioGroup(1)),
                     WrittenNote(0, frac(1, 4), .g4, extras: Extras().settingNonArpeggioGroup(1))]

        #expect(try rolledHarpChordStarts([notes]) == [.c4: 0, .e4: 0, .g4: 0])
    }

    @Test
    func rollHarpChords_withAnArpeggioOnAnyNote_isLeftAlone() throws {
        let notes = [WrittenNote(0, frac(1, 4), .c4),
                     WrittenNote(0, frac(1, 4), .e4),
                     WrittenNote(0, frac(1, 4), .g4, rollOrnamentation())]

        #expect(try rolledHarpChordStarts([notes]) == [.c4: 0, .e4: 0, .g4: 0])
    }

    @Test
    func rollHarpChords_withoutHarpNotes_changesNothing() throws {
        var renderer = try makeRenderer([renderingPart(chordNotes([.c4, .e4, .g4]))])

        renderer.rollHarpChords()

        #expect(renderer.starts == [0, 0, 0])
    }
}
