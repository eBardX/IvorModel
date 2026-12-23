// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

// The pedaler alone, at ♩ = 60 with every note's attack and release a candidate. Times are in
// whole notes.
struct HarpPedalerTests {
}

// MARK: -

extension HarpPedalerTests {
    @Test
    func entries_aWindowOpeningBeforeTheOneBefore_stillFollowsIt() throws {
        //
        // Both moves are on the left foot. The D♯ move's window is (1/2, 3/4], the C♯ move's
        // (0, 1], so the C♯ move comes second but its early candidates (1/8 and 1/2) fall before
        // any the D♯ move could take. Those are weighed as out of order, and the C♯ move still
        // falls under its note, after the D♯ move.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 8), .c4),
                                           WrittenNote(frac(1, 2), frac(1, 8), .d4),
                                           WrittenNote(frac(3, 4), frac(1, 8), "D♯4"),
                                           WrittenNote(1, frac(1, 8), "C♯4")])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0), scoreTime(frac(3, 4)), scoreTime(1)])
        #expect(entries.map { $0.pedals[letter: .d] } == [.natural, .sharp, .sharp])
        #expect(entries.map { $0.pedals[letter: .c] } == [.natural, .natural, .sharp])
    }

    @Test
    func entries_beatStrength_pullsAMoveOntoAStrongBeat() throws {
        //
        // The C♯ move may fall anywhere after 0 up to 1. With every beat alike it falls under the
        // C♯; with 1/2 strong enough to outweigh the move away from its note, it falls there. The
        // C4 dies away at once, so its ringing weighs nothing.
        //
        let notes = [WrittenNote(0, frac(1, 4), .c4),
                     WrittenNote(frac(1, 2), frac(1, 4), .d4),
                     WrittenNote(1, frac(1, 4), "C♯4")]
        let rules = HarpPedalRules(gutRingTime: positiveSeconds(1))
        let plain = try makeHarpPedaler(notes, rules: rules)
        let strong = try makeHarpPedaler(notes, rules: rules) { $0 == scoreTime(frac(1, 2)) ? 4 : 0 }

        #expect(plain.entries().map(\.time) == [scoreTime(0), scoreTime(1)])
        #expect(strong.entries().map(\.time) == [scoreTime(0), scoreTime(frac(1, 2))])
    }

    @Test
    func entries_diatonic_onlyTheStartingSetting() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(frac(1, 4), frac(1, 4), .d4),
                                           WrittenNote(frac(1, 2), frac(1, 4), .e4)])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0)])
        #expect(entries.map(\.pedals) == [.allNatural])
    }

    @Test
    func entries_firstNote_setsItsLetterFreely() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), "B♭4")])
        let entries = pedaler.entries()

        #expect(entries.count == 1)
        #expect(entries.first?.pedals[letter: .b] == .flat)
    }

    @Test
    func entries_from_aNoteAtFromMovesAtFrom() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(1, frac(1, 4), "C♯4")],
                                          from: 1)
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(1)])
        #expect(entries.first?.pedals[letter: .c] == .sharp)
    }

    @Test
    func entries_from_ignoresNotesBefore() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), "C♯4"),
                                           WrittenNote(1, frac(1, 4), .d4)],
                                          from: 1)
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(1)])
        #expect(entries.map(\.pedals) == [.allNatural])
    }

    @Test
    func entries_from_keepsTheStartingSettingForAFirstNote() throws {
        //
        // From a later time, the setting in force is kept: a first note needing another
        // position is a move, not a free setting.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(2, frac(1, 4), "F♯4")],
                                          from: 1)
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(1), scoreTime(2)])
        #expect(entries.map { $0.pedals[letter: .f] } == [.natural, .sharp])
    }

    @Test
    func entries_modulation_movesUnderTheNoteThatNeedsIt() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(1, frac(1, 4), "C♯4")])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0), scoreTime(1)])
        #expect(entries.map { $0.pedals[letter: .c] } == [.natural, .sharp])
    }

    @Test
    func entries_nonAdjacentLettersOnOneFoot_shareAnEntryWhenTheyMustMoveTogether() throws {
        //
        // D and B are both on the left foot but not adjacent, so moving them at once is
        // impossible. With no candidate between the D and B notes and the D♯ and B♭ ones, they
        // still share an entry: every note is covered, and the checks report the combination.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(0, frac(1, 4), .b4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "D♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "B♭4")])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0), scoreTime(frac(1, 4))])
        #expect(entries.last?.pedals[letter: .b] == .flat)
        #expect(entries.last?.pedals[letter: .d] == .sharp)
    }

    @Test
    func entries_nonAdjacentLettersOnOneFoot_splitWhenThereIsTime() throws {
        //
        // The same moves, with the first notes' release at 1/4 a candidate before the D♯ and B♭
        // at 1/2: one move falls there, so the foot never makes the impossible combination.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(0, frac(1, 4), .b4),
                                           WrittenNote(frac(1, 2), frac(1, 4), "D♯4"),
                                           WrittenNote(frac(1, 2), frac(1, 4), "B♭4")])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0), scoreTime(frac(1, 4)), scoreTime(frac(1, 2))])
        #expect(entries.last?.pedals[letter: .b] == .flat)
        #expect(entries.last?.pedals[letter: .d] == .sharp)
    }

    @Test
    func entries_noNotes_onlyTheStartingSetting() throws {
        let start = HarpPedalFixture.fSharp
        let pedaler = try makeHarpPedaler([],
                                          start: start)
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0)])
        #expect(entries.map(\.pedals) == [start])
    }

    @Test
    func entries_twoLettersOnOneFoot_shareAnEntryWhenTheyMustMoveTogether() throws {
        //
        // D and C are both on the left foot and both needed at 1/4, with no candidate between:
        // the two moves share one entry.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "D♯4")])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0), scoreTime(frac(1, 4))])
        #expect(entries.last?.pedals[letter: .c] == .sharp)
        #expect(entries.last?.pedals[letter: .d] == .sharp)
    }

    @Test
    func entries_uncoverableNote_isLeftOut() throws {
        //
        // A note gliding from C to C♯ needs C in two positions at once, so it sets no pedal.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4, endPitch: "C♯4"),
                                           WrittenNote(1, frac(1, 4), .d4)])
        let entries = pedaler.entries()

        #expect(entries.map(\.time) == [scoreTime(0)])
        #expect(entries.map(\.pedals) == [.allNatural])
    }
}
