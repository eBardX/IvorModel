// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkStrandSelectionTests {
}

// MARK: -

extension WorkStrandSelectionTests {
    @Test
    func equality() {
        let noteID = NoteID()

        #expect(Work.StrandSelection.notes([noteID]) == .notes([noteID]))
        #expect(Work.StrandSelection.notes([noteID]) != .notes([NoteID()]))
        #expect(Work.StrandSelection.notes([]) != .whole)
    }

    @Test
    func noteIDs_notes() {
        let noteIDs: Set<NoteID> = [NoteID(), NoteID()]

        #expect(Work.StrandSelection.notes(noteIDs).noteIDs == noteIDs)
    }

    @Test
    func noteIDs_whole_isNil() {
        #expect(Work.StrandSelection.whole.noteIDs == nil)
    }
}
