// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct TemplateSourceNotesTests {
}

// MARK: -

extension TemplateSourceNotesTests {
    @Test
    func init_noteSelection_takesOnlyThoseNotes() throws {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work())
        let g4 = try #require(piano.strands[0].noteTable.last?.noteID)
        let notes = Template.SourceNotes(part: piano,
                                         selection: .strands([piano.strandIDs[0]: .notes([g4])]))

        #expect(notes.isNoteSelection)
        #expect(notes.strands.map(\.strandID) == [piano.strandIDs[0]])
        #expect(notes.noteTable.map(\.startPitch) == [.g4])
    }

    @Test
    func init_someStrands_keepsScoreOrder() {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work())
        let notes = Template.SourceNotes(part: piano,
                                         selection: .strands([piano.strandIDs[1]: .whole, piano.strandIDs[0]: .whole]))

        #expect(!notes.isNoteSelection)
        #expect(notes.strands.map(\.strandID) == piano.strandIDs)
    }

    @Test
    func init_whole_mergesEveryStrandInTimeOrder() {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work())
        let notes = Template.SourceNotes(part: piano, selection: .whole)

        #expect(!notes.isNoteSelection)
        #expect(notes.part.partID == piano.partID)
        #expect(notes.strands.count == 2)
        #expect(notes.noteTable.map(\.startPitch) == [.e4, .c3, .g4])
    }

    @Test
    func leadingStrand_aStrandWithNoNotesNeverLeads() {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work())
        let (right, left) = (piano.strandIDs[0], piano.strandIDs[1])
        let emptyFirst = Template.SourceNotes(part: piano, selection: .strands([right: .notes([]), left: .whole]))
        let emptyLast = Template.SourceNotes(part: piano, selection: .strands([right: .whole, left: .notes([])]))

        #expect(emptyFirst.leadingStrand.strandID == left)
        #expect(emptyLast.leadingStrand.strandID == right)
    }

    @Test
    func leadingStrand_firstAttackWins() throws {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work())
        let g4 = try #require(piano.strands[0].noteTable.last?.noteID)
        let c3 = try #require(piano.strands[1].noteTable.first?.noteID)

        //
        // Of the chosen notes, the left hand's C3 (at 1) starts before the right hand's G4 (at 3).
        //
        let notes = Template.SourceNotes(part: piano,
                                         selection: .strands([piano.strandIDs[0]: .notes([g4]),
                                                              piano.strandIDs[1]: .notes([c3])]))

        #expect(notes.leadingStrand.strandID == piano.strandIDs[1])
    }

    @Test
    func leadingStrand_tieGoesToTheFirstInScoreOrder() {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work(leftAttack: 0))
        let notes = Template.SourceNotes(part: piano, selection: .whole)

        #expect(notes.leadingStrand.strandID == piano.strandIDs[0])
    }

    @Test
    func leadingStrand_withoutNotes() {
        let piano = TemplateSourceFixture.piano(TemplateSourceFixture.work())
        let notes = Template.SourceNotes(part: piano,
                                         selection: .strands([piano.strandIDs[1]: .notes([])]))

        #expect(notes.leadingStrand.strandID == piano.strandIDs[1])
        #expect(Template.SourceNotes(part: piano, selection: .strands([:])).leadingStrand.strandID == piano.strandIDs[0])
    }
}
