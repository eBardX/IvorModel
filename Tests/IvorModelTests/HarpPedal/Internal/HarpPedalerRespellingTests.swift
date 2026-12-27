// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct HarpPedalerRespellingTests {
}

// MARK: -

extension HarpPedalerRespellingTests {
    @Test(arguments: 0..<6)
    func respelled_anyNotes_neverMoveTwoPedalsOnOneFoot(seed: Int) throws {
        let pedaler = try makeHarpPedaler(randomHarpNotes(seed: seed, stepCount: 6))

        #expect(!movesTwoPedalsOnOneFoot(pedaler.respelled { _, _ in true }.entries()))
    }

    @Test
    func respelled_doubleAccidental_isCovered() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), "F𝄪4")])
        let respelled = pedaler.respelled { _, _ in true }

        #expect(pedaler.plan().uncoveredCount == 1)
        #expect(respelled.plan().uncoveredCount == 0)
        #expect(Array(respelled.spelling.values) == [["F𝄪4": .g4]])
    }

    @Test
    func respelled_movesSaved_changesTheSpellingNotTheNotes() throws {
        //
        // F and F♯ in alternation: with each F♯ as G♭, no pedal moves.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .f4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "F♯4"),
                                           WrittenNote(frac(1, 2), frac(1, 4), .f4),
                                           WrittenNote(frac(3, 4), frac(1, 4), "F♯4")])
        let respelled = pedaler.respelled { _, _ in true }

        #expect(pedaler.plan().moves.count == 3)
        #expect(respelled.plan().moves.isEmpty)
        #expect(respelled.startPitches == [.f4, "G♭4", .f4, "G♭4"])
        #expect(respelled.endPitches == respelled.startPitches)
        #expect(respelled.spelling.count == 2)
        #expect(respelled.notes.map(\.note.startPitch) == pedaler.startPitches)
    }

    @Test
    func respelled_nothingAccepted_changesNoSpelling() throws {
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .f4),
                                           WrittenNote(frac(1, 4), frac(1, 4), "F♯4"),
                                           WrittenNote(frac(1, 2), frac(1, 4), .f4)])
        let respelled = pedaler.respelled { _, _ in false }

        #expect(respelled.spelling.isEmpty)
        #expect(respelled.startPitches == pedaler.startPitches)
    }
}
