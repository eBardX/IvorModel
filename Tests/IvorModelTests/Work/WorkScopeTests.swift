// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkScopeTests {
}

// MARK: -

extension WorkScopeTests {
    @Test
    func isEmpty_andUnion() {
        #expect(Work.Scope(parts: []).isEmpty)
        #expect(!Work.Scope.all.isEmpty)
        #expect(Work.Scope(parts: []).union(.all) == .all)
    }

    @Test
    func resolved_all_takesEveryPartWhole() throws {
        let work = ScopeFixture.work()
        let resolution = try Work.Scope.all.resolved(in: work.content.body)

        #expect(resolution.selections == [ScopeFixture.pianoID(work): .whole, ScopeFixture.fluteID(work): .whole])
        #expect(resolution.coversWork)
    }

    @Test
    func resolved_everyPartNamed_coversTheWork() throws {
        let work = ScopeFixture.work()
        let resolution = try Work.Scope(parts: work.partIDs).resolved(in: work.content.body)

        #expect(resolution.coversWork)
    }

    @Test
    func resolved_mixes_wholeAbsorbsItsParts() throws {
        let work = ScopeFixture.work()
        let piano = ScopeFixture.piano(work)
        let rightHandNote = try #require(piano.strands[0].noteTable.first?.noteID)
        let leftHandNote = try #require(piano.strands[1].noteTable.first?.noteID)
        let scope = Work.Scope(strands: [piano.strandIDs[0]])
            .union(Work.Scope(notes: [rightHandNote, leftHandNote]))
            .union(Work.Scope(parts: [ScopeFixture.fluteID(work)]))
        let resolution = try scope.resolved(in: work.content.body)

        #expect(resolution.selections == [piano.partID: .strands([piano.strandIDs[0]: .whole,
                                                                  piano.strandIDs[1]: .notes([leftHandNote])]),
                                          ScopeFixture.fluteID(work): .whole])
    }

    @Test
    func resolved_notesNeverAddUp() throws {
        let work = ScopeFixture.work()
        let piano = ScopeFixture.piano(work)
        let noteIDs = Set(piano.strands[0].noteTable.map(\.noteID))
        let resolution = try Work.Scope(notes: noteIDs).resolved(in: work.content.body)

        #expect(resolution.selections == [piano.partID: .strands([piano.strandIDs[0]: .notes(noteIDs)])])
    }

    @Test
    func resolved_oneStrand_takesOnlyThatStrand() throws {
        let work = ScopeFixture.work()
        let (rightHand, _) = ScopeFixture.hands(work)
        let resolution = try Work.Scope(strands: [rightHand]).resolved(in: work.content.body)

        #expect(resolution.selections == [ScopeFixture.pianoID(work): .strands([rightHand: .whole])])
        #expect(!resolution.coversWork)
    }

    @Test
    func resolved_unknownIDs_throw() {
        let body = ScopeFixture.work().content.body
        let partID = PartID()
        let strandID = StrandID()
        let noteID = NoteID()

        #expect(throws: Work.Error.unknownPartID(partID)) { try Work.Scope(parts: [partID]).resolved(in: body) }
        #expect(throws: Work.Error.unknownStrandID(strandID)) { try Work.Scope(strands: [strandID]).resolved(in: body) }
        #expect(throws: Work.Error.unknownNoteID(noteID)) { try Work.Scope(notes: [noteID]).resolved(in: body) }
    }

    @Test
    func resolved_wholePart_absorbsItsStrandsAndNotes() throws {
        let work = ScopeFixture.work()
        let piano = ScopeFixture.piano(work)
        let noteID = try #require(piano.strands[1].noteTable.first?.noteID)
        let scope = Work.Scope(parts: [piano.partID])
            .union(Work.Scope(strands: [piano.strandIDs[0]]))
            .union(Work.Scope(notes: [noteID]))

        #expect(try scope.resolved(in: work.content.body).selections == [piano.partID: .whole])
    }

    @Test
    func resolved_wholesAddUp() throws {
        let work = ScopeFixture.work()
        let (rightHand, leftHand) = ScopeFixture.hands(work)
        let scope = Work.Scope(strands: [rightHand]).union(Work.Scope(strands: [leftHand]))
        let resolution = try scope.resolved(in: work.content.body)

        #expect(resolution.selections == [ScopeFixture.pianoID(work): .whole])
    }

    @Test
    func scopeMatching_byAttackOrSounding() throws {
        let work = ScopeFixture.work()
        let byAttack = Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(frac(1, 2))...scoreTime(1))
        let bySounding = Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(frac(1, 2))...scoreTime(1),
                                                               timeMatch: .sounding)

        #expect(try ScopeFixture.pitches(work, work.scope(matching: byAttack)) == [.c3, .g4])
        #expect(try ScopeFixture.pitches(work, work.scope(matching: bySounding)) == [.c3, .e4, .g4, .c5])
    }

    @Test
    func scopeMatching_byStartEndOrEither() throws {
        var work = ScopeFixture.work()
        let fluteID = ScopeFixture.fluteID(work)

        _ = try work.modifyPart(fluteID, as: Part<ScoreTime, Pitch>.self) { part in
            part.strands[0].noteTable.insert(attack: 2, duration: 1, startPitch: .c4, endPitch: .c6)
        }

        let range = Pitch.c6...Pitch.c6
        let start = try work.scope(matching: Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: range, pitchMatch: .start))
        let end = try work.scope(matching: Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: range, pitchMatch: .end))
        let either = try work.scope(matching: Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.c4...Pitch.c4))

        #expect(try ScopeFixture.pitches(work, start).isEmpty)
        #expect(try ScopeFixture.pitches(work, end) == [.c4])
        #expect(try ScopeFixture.pitches(work, either) == [.c4])
    }

    @Test
    func scopeMatching_withinAScope_andMismatchedTypes() throws {
        let work = ScopeFixture.work()
        let (_, leftHand) = ScopeFixture.hands(work)
        let everything = Work.Scope.Criteria<ScoreTime, Pitch>()

        #expect(try ScopeFixture.pitches(work, work.scope(matching: everything, within: Work.Scope(strands: [leftHand]))) == [.c3])
        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.scope(matching: Work.Scope.Criteria<WallTime, Pitch>())
        }
        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.scope(matching: Work.Scope.Criteria<ScoreTime, NoteNumber>())
        }
    }
}
