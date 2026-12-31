// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct OrnamentWriterReplacementNoteTests {
}

// MARK: -

extension OrnamentWriterReplacementNoteTests {
    @Test
    func init_storesEveryField() throws {
        let noteID = NoteID()
        let rendered = try #require(makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4)])]).renderedNotes(of: 0).first)
        let note = OrnamentWriter<ScoreTime, Pitch>.Replacement.Note(isMainPitch: true,
                                                                     rendered: rendered,
                                                                     noteID: noteID,
                                                                     ornamentation: measuredTremolo())

        #expect(note.isMainPitch)
        #expect(note.noteID == noteID)
        #expect(note.ornamentation == measuredTremolo())
        #expect(note.rendered.sourceID == rendered.sourceID)
    }

    @Test
    func ornamentation_isNoneByDefault() throws {
        let rendered = try #require(makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4)])]).renderedNotes(of: 0).first)

        #expect(OrnamentWriter<ScoreTime, Pitch>.Replacement.Note(isMainPitch: false, rendered: rendered, noteID: NoteID()).ornamentation == nil)
    }
}
