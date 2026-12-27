// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing
import XestiNumbers

struct HarpPedalerSeparationTests {
}

// MARK: -

extension HarpPedalerSeparationTests {
    @Test
    func separated_noPair_leavesNothingOut() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "C♯4")])

        #expect(pedaler.separated().omittedNoteIDs.isEmpty)
    }

    @Test
    func separated_pairForced_leavesOneOfItsNotesOut() throws {
        //
        // C and D are both on the left foot, and nothing falls between their two positions.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(0, frac(1, 4), .d4),
                                           WrittenNote(0, frac(1, 4), .a4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "D♯4")])
        let separated = pedaler.separated()
        let omitted = pedaler.notes.filter { separated.omittedNoteIDs.contains($0.sourceNoteID) }

        #expect(pedaler.plan().uncoveredCount == 0)
        #expect(pedaler.plan().moves.count == 2)
        #expect(omitted.count == 1)
        #expect(omitted.allSatisfy { $0.note.startPitch != .a4 })
        #expect(separated.plan().uncoveredCount == 1)
        #expect(!movesTwoPedalsOnOneFoot(separated.entries()))
    }

    @Test
    func separated_pairOnTwoFeet_leavesNothingOut() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(0, frac(1, 4), .f4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                           WrittenNote(frac(1, 4), frac(1, 4), "F♯4")])

        #expect(pedaler.separated().omittedNoteIDs.isEmpty)
    }
}
