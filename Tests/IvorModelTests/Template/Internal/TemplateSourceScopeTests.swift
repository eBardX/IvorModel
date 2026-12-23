// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing

struct TemplateSourceScopeTests {
}

// MARK: -

extension TemplateSourceScopeTests {
    @Test
    func init_emptyScope_throws() {
        let work = TemplateSourceFixture.work()

        #expect(throws: Template.Error.sourceIsEmpty) {
            try Template.SourceScope(Work.Scope(parts: []), in: work)
        }
    }

    @Test
    func init_scopeSpanningParts_throws() {
        let work = TemplateSourceFixture.work()

        #expect(throws: Template.Error.sourceSpansParts) {
            try Template.SourceScope(.all, in: work)
        }
    }

    @Test
    func init_someStrands() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, _) = TemplateSourceFixture.hands(work)
        let scope = try Template.SourceScope(Work.Scope(strands: [rightHand]), in: work)

        #expect(scope.partID == TemplateSourceFixture.pianoID(work))
        #expect(scope.selection == .strands([rightHand: .whole]))
    }

    @Test
    func init_storesPartAndSelection() {
        let partID = PartID()
        let scope = Template.SourceScope(partID: partID, selection: .whole)

        #expect(scope.partID == partID)
        #expect(scope.selection == .whole)
    }

    @Test
    func init_unknownIDs_throwTemplateErrors() {
        let work = TemplateSourceFixture.work()
        let noteID = NoteID()
        let partID = PartID()
        let strandID = StrandID()

        #expect(throws: Template.Error.noteNotFound(noteID)) {
            try Template.SourceScope(Work.Scope(notes: [noteID]), in: work)
        }
        #expect(throws: Template.Error.partNotFound(partID)) {
            try Template.SourceScope(Work.Scope(parts: [partID]), in: work)
        }
        #expect(throws: Template.Error.strandNotFound(strandID)) {
            try Template.SourceScope(Work.Scope(strands: [strandID]), in: work)
        }
    }

    @Test
    func init_wholePart() throws {
        let work = TemplateSourceFixture.work()
        let pianoID = TemplateSourceFixture.pianoID(work)
        let scope = try Template.SourceScope(Work.Scope(parts: [pianoID]), in: work)

        #expect(scope.partID == pianoID)
        #expect(scope.selection == .whole)
    }

    @Test
    func notes_findsItsPart() throws {
        let work = TemplateSourceFixture.work()
        let piano = TemplateSourceFixture.piano(work)
        let scope = Template.SourceScope(partID: piano.partID, selection: .whole)
        let notes = try #require(scope.notes(in: [piano]))

        #expect(notes.part.partID == piano.partID)
        #expect(notes.noteTable.count == 3)
    }

    @Test
    func notes_partNotThere_isNil() {
        let scope = Template.SourceScope(partID: PartID(), selection: .whole)

        #expect(scope.notes(in: [Part<ScoreTime, Pitch>(name: "Flute")]) == nil)
    }
}
