// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct OrnamentWriterReplacementTests {
}

// MARK: -

extension OrnamentWriterReplacementTests {
    @Test
    func init_storesEveryField() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4)])])
        let source = renderer.sources[0]
        let notes = renderer.renderedNotes(of: 0).map {
            OrnamentWriter<ScoreTime, Pitch>.Replacement.Note(isMainPitch: true, rendered: $0, noteID: source.noteID)
        }
        let replacement = OrnamentWriter<ScoreTime, Pitch>.Replacement(notes: notes, source: source)

        #expect(replacement.notes.map(\.noteID) == [source.noteID])
        #expect(replacement.source.noteID == source.noteID)
        #expect(replacement.source.release == frac(1, 4))
    }
}
