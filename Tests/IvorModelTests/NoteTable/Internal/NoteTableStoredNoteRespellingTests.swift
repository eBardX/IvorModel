// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct NoteTableStoredNoteRespellingTests {
}

// MARK: -

extension NoteTableStoredNoteRespellingTests {
    @Test
    func accepts_aPartnerLeftToARule_never() throws {
        #expect(try !storedScoreNote("F♯4", trillOrnamentation(written: nil)).accepts(spelling: ["F♯4": "G♭4"]))
    }

    @Test
    func accepts_aPartnerOnTheWrongSide_doesNot() throws {
        //
        // B♯3 names the same key as C4, but as written it's below C♭4.
        //
        let note = try storedScoreNote("C♭4", trillOrnamentation(written: .c4))

        #expect(!note.accepts(spelling: [.c4: "B♯3"]))
        #expect(note.accepts(spelling: ["C♭4": .b3]))
    }

    @Test
    func accepts_twoPitchesBecomingOne_doesNot() throws {
        #expect(try !storedScoreNote("E♯4", slashedGrace(.f4)).accepts(spelling: ["E♯4": .f4]))
    }

    @Test
    func respelled_changesEveryPitchNamed() throws {
        let note = try storedScoreNote("F♯4", slashedGrace("F♯4"))
        let respelled = note.respelled(["F♯4": "G♭4"])

        #expect(respelled.noteID == note.noteID)
        #expect(respelled.startPitch == "G♭4")
        #expect(respelled.endPitch == "G♭4")
        #expect(respelled.ornamentation?.pitches == ["G♭4"])
    }

    @Test
    func respelled_leavesPitchesNotNamed() throws {
        let note = try storedScoreNote("F♯4", slashedGrace(.e4))
        let respelled = note.respelled(["F♯4": "G♭4"])

        #expect(respelled.startPitch == "G♭4")
        #expect(respelled.ornamentation?.pitches == [.e4])
    }
}
