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
    func init_storesPartAndSelection() {
        let partID = PartID()
        let scope = Template.SourceScope(partID: partID, selection: .whole)

        #expect(scope.partID == partID)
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

    @Test
    func resolve_emptyScope_throws() {
        let work = TemplateSourceFixture.work()

        #expect(throws: Template.Error.sourceIsEmpty) {
            try Template.SourceScope.resolve(Work.Scope(parts: []), in: work)
        }
    }

    @Test
    func resolve_leavesOutPartsWithoutNotes() throws {
        var work = TemplateSourceFixture.work()
        let emptyID = try work.addPart(name: "Oboe")

        #expect(try Template.SourceScope.resolve(.all, in: work).map(\.partID) == Array(work.partIDs.prefix(2)))
        #expect(try Template.SourceScope.resolve(.all, in: work, startingWith: emptyID).map(\.partID) == Array(work.partIDs.prefix(2)))
        #expect(try Template.SourceScope.resolve(Work.Scope(parts: [emptyID]), in: work).map(\.partID) == [emptyID])
    }

    @Test
    func resolve_severalPartsAllWithoutNotes_throws() {
        let parts = [Part<ScoreTime, Pitch>(name: "A"), Part<ScoreTime, Pitch>(name: "B")]
        let work = Work(content: .standardScore(parts, TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Template.Error.sourceIsEmpty) {
            try Template.SourceScope.resolve(.all, in: work)
        }
    }

    @Test
    func resolve_someStrands() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, _) = TemplateSourceFixture.hands(work)
        let scopes = try Template.SourceScope.resolve(Work.Scope(strands: [rightHand]), in: work)

        #expect(scopes.map(\.partID) == [TemplateSourceFixture.pianoID(work)])
        #expect(scopes.map(\.selection) == [.strands([rightHand: .whole])])
    }

    @Test
    func resolve_startingPartComesFirst() throws {
        let work = TemplateSourceFixture.work()
        let (pianoID, fluteID) = (work.partIDs[0], work.partIDs[1])

        #expect(try Template.SourceScope.resolve(.all, in: work).map(\.partID) == [pianoID, fluteID])
        #expect(try Template.SourceScope.resolve(.all, in: work, startingWith: fluteID).map(\.partID) == [fluteID, pianoID])
    }

    @Test
    func resolve_startingPartOutsideTheScope_throws() {
        let work = TemplateSourceFixture.work()
        let (pianoID, fluteID) = (work.partIDs[0], work.partIDs[1])

        #expect(throws: Template.Error.partNotFound(fluteID)) {
            try Template.SourceScope.resolve(Work.Scope(parts: [pianoID]), in: work, startingWith: fluteID)
        }
    }

    @Test
    func resolve_unknownIDs_throwTemplateErrors() {
        let work = TemplateSourceFixture.work()
        let noteID = NoteID()
        let partID = PartID()
        let strandID = StrandID()

        #expect(throws: Template.Error.noteNotFound(noteID)) {
            try Template.SourceScope.resolve(Work.Scope(notes: [noteID]), in: work)
        }
        #expect(throws: Template.Error.partNotFound(partID)) {
            try Template.SourceScope.resolve(Work.Scope(parts: [partID]), in: work)
        }
        #expect(throws: Template.Error.strandNotFound(strandID)) {
            try Template.SourceScope.resolve(Work.Scope(strands: [strandID]), in: work)
        }
    }
}
