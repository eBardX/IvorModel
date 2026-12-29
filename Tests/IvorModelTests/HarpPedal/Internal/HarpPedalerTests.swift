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
    func entries_adjacentLettersOnOneFoot_splitWhateverWarningsThatBrings() throws {
        //
        // B moves at 1/4, and C and D both move for the notes at 1, three seconds later. Split, one
        // moves at 3/4, too soon after B and too soon before the other: two more warnings, but
        // better than one foot moving both.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .b4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "B♭4"),
                                           WrittenNote(frac(1, 2), frac(1, 4), .c4),
                                           WrittenNote(frac(1, 2), frac(1, 4), .d4),
                                           WrittenNote(1, frac(1, 4), "C♯4"),
                                           WrittenNote(1, frac(1, 4), "D♯4")])

        #expect(pedaler.entries().map(\.time) == [scoreTime(0), scoreTime(frac(1, 4)), scoreTime(frac(3, 4)), scoreTime(1)])
    }

    @Test(arguments: 0..<60)
    func entries_anyNotes_neverMoveTwoPedalsOnOneFoot(seed: Int) throws {
        //
        // Every third pedals from the middle, from all naturals.
        //
        let isPartial = seed.isMultiple(of: 3)
        let entries = try makeHarpPedaler(randomHarpNotes(seed: seed, stepCount: 24),
                                          from: isPartial ? 1 : nil).entries()
        let start = isPartial ? [(time: scoreTime(0), pedals: HarpPedals.allNatural)] : []

        #expect(!movesTwoPedalsOnOneFoot(start + entries))
    }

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
        let rules = HarpPedalRules(midLowRingTime: positiveSeconds(1))
        let plain = try makeHarpPedaler(notes, rules: rules)
        let strong = try makeHarpPedaler(notes, rules: rules) { $0 == scoreTime(frac(1, 2)) ? 4 : 0 }

        #expect(plain.entries().map(\.time) == [scoreTime(0), scoreTime(1)])
        #expect(strong.entries().map(\.time) == [scoreTime(0), scoreTime(frac(1, 2))])
    }

    @Test
    func entries_beatStrength_waitsForAStringStillRinging() throws {
        //
        // The strong beat at 1/2 draws the C♯ move, 2 seconds after the C: long enough for a C5,
        // but not for a C4.
        //
        #expect(try strongBeatEntryTimes(after: .c5) == [scoreTime(0), scoreTime(frac(1, 2))])
        #expect(try strongBeatEntryTimes(after: .c4) == [scoreTime(0), scoreTime(1)])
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
    func entries_nonAdjacentLettersOnOneFoot_leaveANoteUncoveredWhenTheyMustMoveTogether() throws {
        //
        // D and B are both on the left foot, with no candidate between the D and B notes and the
        // D♯ and B♭ ones: one of the notes is left out.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(0, frac(1, 4), .b4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "D♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "B♭4")])

        #expect(!movesTwoPedalsOnOneFoot(pedaler.entries()))
        #expect(pedaler.separated().plan().uncoveredCount == 1)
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
    func entries_pairOnEachFootForcedTogether_moveOnePedalOnEach() throws {
        let first: [Pitch] = [.c4, .d4, .f4, .g4]
        let second: [Pitch] = ["C♯4", "D♯4", "F♯4", "G♯4"]
        let pedaler = try makeHarpPedaler(first.map { WrittenNote(0, frac(1, 4), $0) }
            + second.map { WrittenNote(frac(1, 4), frac(1, 4), $0) })

        #expect(!movesTwoPedalsOnOneFoot(pedaler.entries()))
        #expect(pedaler.separated().plan().uncoveredCount == 2)
    }

    @Test
    func entries_pairsForcedOnce_everyLaterNoteIsCovered() throws {
        //
        // Only one of C♯ and D♯ can be covered at 1/4, but both are again at 1.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "D♯4"),
                                           WrittenNote(1, frac(1, 4), "C♯4"),
                                           WrittenNote(1, frac(1, 4), "D♯4")])
        let entries = pedaler.entries()

        #expect(!movesTwoPedalsOnOneFoot(entries))
        #expect(entries.last?.pedals.covers("C♯4") == true)
        #expect(entries.last?.pedals.covers("D♯4") == true)
        #expect(pedaler.separated().plan().uncoveredCount == 1)
    }

    @Test
    func entries_threeAdjacentPedalsOnOneFoot_splitWhenThereIsTime() throws {
        //
        // D, C and B are each next to another on the left foot, but no foot moves three at once.
        // The C4, D4 and B4 end at 1/4, so one of the moves can fall there.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .b4),
                                           WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(frac(1, 2), frac(1, 4), "B♭4"),
                                           WrittenNote(frac(1, 2), frac(1, 4), "C♯4"),
                                           WrittenNote(frac(1, 2), frac(1, 4), "D♯4")])
        let entries = pedaler.entries()

        #expect(zip(entries, entries.dropFirst()).allSatisfy { $1.pedals.changes(from: $0.pedals).count <= 2 })
        #expect(entries.last?.pedals.covers("D♯4") == true)
    }

    @Test
    func entries_twoLettersOnOneFoot_leaveANoteUncoveredWhenTheyMustMoveTogether() throws {
        //
        // D and C are adjacent on the left foot and both needed at 1/4, with no candidate between.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "D♯4")])

        #expect(!movesTwoPedalsOnOneFoot(pedaler.entries()))
        #expect(pedaler.separated().plan().uncoveredCount == 1)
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
