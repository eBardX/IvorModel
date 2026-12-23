// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkTracedNoteTests {
}

// MARK: -

extension WorkTracedNoteTests {
    @Test
    func init_storesValues() throws {
        var table = ScoreNotes()

        table.insert(attack: 1, duration: 1, pitch: .c4)

        let note = try #require(table.first)
        let sourceNoteID = NoteID()
        let strandID = StrandID()
        let traced = Work.TracedNote(note: note,
                                     sourceNoteID: sourceNoteID,
                                     strandID: strandID)

        #expect(traced.note == note)
        #expect(traced.sourceNoteID == sourceNoteID)
        #expect(traced.strandID == strandID)
    }
}
