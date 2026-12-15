// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkCopiedNotesTests {
}

// MARK: -

extension WorkCopiedNotesTests {
    @Test
    func equality() {
        let strandID = StrandID()
        var copied1 = Work.CopiedNotes()
        var copied2 = Work.CopiedNotes()

        copied1.strandIDs = [strandID]
        copied2.strandIDs = [strandID]

        #expect(copied1 == copied2)
    }

    @Test
    func inequality() {
        let noteID = NoteID()
        let empty = Work.CopiedNotes()
        var withNote = empty
        var withPart = empty
        var withStrand = empty

        withNote.noteIDs = [noteID: NoteID()]
        withPart.partIDs = [PartID()]
        withStrand.strandIDs = [StrandID()]

        #expect(withNote != empty)
        #expect(withPart != empty)
        #expect(withStrand != empty)
    }

    @Test
    func init_isEmpty() {
        let copied = Work.CopiedNotes()

        #expect(copied.noteIDs.isEmpty)
        #expect(copied.partIDs.isEmpty)
        #expect(copied.strandIDs.isEmpty)
    }
}
