// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkNoteEditingTests {
}

// MARK: -

extension WorkNoteEditingTests {
    @Test
    func copyNotes_fromAnotherWork_bracketsStayApart() throws {
        let source = try bracketedWork()
        var work = try bracketedWork()
        let sourcePart = try #require(source.part(source.partIDs[0], as: Part<ScoreTime, Pitch>.self))
        let strandID = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)).strands[0].strandID

        try work.copyNotes(Set(sourcePart.strands[0].noteTable.map(\.noteID)), from: source, to: strandID)

        let noteTable = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)).strands[0].noteTable

        #expect(noteTable.compactMap { $0.extras?.nonArpeggioGroup?.uintValue }.sorted() == [1, 1, 2, 2])
    }

    @Test
    func copyNotes_fromAnotherWork_copiesUnderNewIDs() throws {
        let source = slurredViolinWork()
        var work = slurredViolinWork()
        let (_, copies) = violinStrandIDs(work)
        let originals = violinStrands(source)[0].noteTable.map(\.noteID)
        let copied = try work.copyNotes(Set(originals), from: source, to: copies)

        #expect(Set(copied.keys) == Set(originals))
        #expect(violinStrands(work)[1].noteTable.map(\.noteID).sorted { $0.stringValue < $1.stringValue }
            == copied.values.sorted { $0.stringValue < $1.stringValue })
        #expect(violinStrands(work)[1].noteTable.map(\.startPitch) == [.c4, .d4, .e4])
        #expect(slurMarkers(in: violinStrands(work)[1]) == [[Extra.slurStart.name], [], [Extra.slurEnd.name]])
        #expect(violinStrands(work)[0].noteTable.count == 3)
        #expect(work.content.invariantError == nil)
    }

    @Test
    func copyNotes_fromAnotherWork_halfOfASlur_dropsTheUnpairedHalf() throws {
        let source = slurredViolinWork()
        var work = slurredViolinWork()
        let (_, copies) = violinStrandIDs(work)
        let start = try #require(violinStrands(source)[0].noteTable.first?.noteID)

        try work.copyNotes([start], from: source, to: copies)

        #expect(slurMarkers(in: violinStrands(work)[1]) == [[]])
    }

    @Test
    func copyNotes_fromAnotherWork_refusals() throws {
        var work = slurredViolinWork()
        let (melody, _) = violinStrandIDs(work)
        let wall = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))
        let keyboard = Work(content: .empty(timeBasis: .score, pitchNotation: .keyboard))
        let noteID = NoteID()

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.copyNotes([], from: wall, to: melody)
        }
        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.copyNotes([], from: keyboard, to: melody)
        }
        #expect(throws: Work.Error.unknownNoteID(noteID)) {
            try work.copyNotes([noteID], from: slurredViolinWork(), to: melody)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) { try work.copyNotes([], from: work, to: melody) }
    }

    @Test
    func copyNotes_fromAnotherWork_rollAcrossStrands_staysOneRoll() throws {
        let source = try renderingWork([rolledAcrossStrandsPart()])
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)

        try work.copyNotes(allNoteIDs(of: rolledAcrossStrandsPart(in: source)), from: source, to: rightHand)

        //
        // The piano's own roll is group 1, and the copied one is group 2, whichever strand each of
        // its notes came from.
        //
        #expect(StrandFixture.piano(work).arpeggioGroups == [1, 2])
    }

    @Test
    func copyNotes_fromAnotherWork_rolledNote_getsAFreshArpeggioGroup() throws {
        let source = StrandFixture.work()
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)
        let c5 = try #require(StrandFixture.flute(source).strands[0].noteTable.first)
        let copied = try work.copyNotes([c5.noteID], from: source, to: rightHand)
        let copyID = try #require(copied[c5.noteID])
        let copy = try #require(StrandFixture.piano(work).strands[0].noteTable.first { $0.noteID == copyID })

        //
        // The piano's own roll is group 1, so the flute's C5 gets group 2.
        //
        #expect(copy.ornamentation?.arpeggio?.group == ArpeggioGroup(uintValue: 2))
        #expect(StrandFixture.piano(work).arpeggioGroups.count == 2)
    }

    @Test
    func copyNotes_fromAnotherWork_rollsOfTwoParts_stayApart() throws {
        let source = try renderingWork([rolledAcrossStrandsPart(), rolledAcrossStrandsPart()])
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)
        let noteIDs = try allNoteIDs(of: rolledAcrossStrandsPart(in: source, at: 0))
            .union(allNoteIDs(of: rolledAcrossStrandsPart(in: source, at: 1)))

        try work.copyNotes(noteIDs, from: source, to: rightHand)

        #expect(StrandFixture.piano(work).arpeggioGroups == [1, 2, 3])
    }

    @Test
    func copyNotes_fromASnapshot_copiesNotesSinceRemoved() throws {
        var work = slurredViolinWork()
        let (melody, _) = violinStrandIDs(work)
        let originals = Set(violinStrands(work)[0].noteTable.map(\.noteID))
        let snapshot = work

        try work.removeNotes(originals)
        try work.copyNotes(originals, from: snapshot, to: melody)

        #expect(violinStrands(work)[0].noteTable.map(\.startPitch) == [.c4, .d4, .e4])
        #expect(Set(violinStrands(work)[0].noteTable.map(\.noteID)).isDisjoint(with: originals))
        #expect(slurIDs(in: violinStrands(work)[0]) == ["1"])
    }

    @Test
    func copyNotes_givesNewIDsAndLeavesTheOriginals() throws {
        var work = StrandFixture.work()
        let (_, leftHand) = StrandFixture.hands(work)
        let originals = StrandFixture.piano(work).strands[0].noteTable.map(\.noteID)
        let copies = try work.copyNotes(Set(originals), to: leftHand)
        let piano = StrandFixture.piano(work)

        #expect(Set(copies.keys) == Set(originals))
        #expect(Set(copies.values).isDisjoint(with: originals))
        #expect(piano.strands[0].noteTable.map(\.noteID) == originals)
        #expect(Set(piano.strands[1].noteTable.map(\.noteID)).isSuperset(of: copies.values))
        #expect(work.content.invariantError == nil)
    }

    @Test
    func copyNotes_halfOfASlur_dropsTheUnpairedHalf() throws {
        var work = slurredViolinWork()
        let (_, copies) = violinStrandIDs(work)
        let start = try #require(violinStrands(work)[0].noteTable.first?.noteID)

        _ = try work.copyNotes([start], to: copies)

        #expect(slurMarkers(in: violinStrands(work)[1]) == [[]])
        #expect(slurMarkers(in: violinStrands(work)[0]) == [[Extra.slurStart.name], [], [Extra.slurEnd.name]])
    }

    @Test
    func copyNotes_slurIDInUse_getsAnUnusedOne() throws {
        var work = slurredViolinWork()
        let (melody, _) = violinStrandIDs(work)

        try work.copyNotes(Set(violinStrands(work)[0].noteTable.map(\.noteID)), to: melody)

        #expect(slurIDs(in: violinStrands(work)[0]) == ["1", "2"])
        #expect(slurMarkers(in: violinStrands(work)[0]).filter { !$0.isEmpty }.count == 4)
    }

    @Test
    func copyNotes_wholeSlur_keepsItInTheCopies() throws {
        var work = slurredViolinWork()
        let (_, copies) = violinStrandIDs(work)

        _ = try work.copyNotes(Set(violinStrands(work)[0].noteTable.map(\.noteID)), to: copies)

        #expect(slurMarkers(in: violinStrands(work)[1]) == [[Extra.slurStart.name], [], [Extra.slurEnd.name]])
    }

    @Test
    func mergeStrands_differentParts_throws() throws {
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)
        let fluteStrand = try #require(StrandFixture.flute(work).strandIDs.first)

        #expect(throws: Work.Error.strandsInDifferentParts) {
            try work.mergeStrands([rightHand, fluteStrand])
        }
    }

    @Test
    func mergeStrands_firstKeepsItsNameAndTables() throws {
        var work = StrandFixture.work()
        let (rightHand, leftHand) = StrandFixture.hands(work)
        let leftNote = try #require(StrandFixture.piano(work).strands[1].noteTable.first?.noteID)

        try work.shiftStrand(leftHand, to: 0)

        #expect(try work.mergeStrands([rightHand, leftHand]) == leftHand)

        let piano = StrandFixture.piano(work)

        #expect(piano.strandIDs == [leftHand])
        #expect(piano.strands[0].name == "LH")
        #expect(piano.strands[0].dynamicMap?.map(\.dynamic) == [.f])
        #expect(piano.strands[0].noteTable.map(\.startPitch).sorted() == [.c3, .e4, .g4])
        #expect(piano.strands[0].noteTable.contains { $0.noteID == leftNote })
        #expect(try work.mergeStrands([]) == nil)
    }

    @Test
    func moveNotes_halfOfASlur_dropsItFromBothStrands() throws {
        var work = slurredViolinWork()
        let (_, copies) = violinStrandIDs(work)
        let end = try #require(violinStrands(work)[0].noteTable.last?.noteID)

        try work.moveNotes([end], to: copies)

        #expect(slurMarkers(in: violinStrands(work)[0]) == [[], []])
        #expect(slurMarkers(in: violinStrands(work)[1]) == [[]])
    }

    @Test
    func moveNotes_refusals() {
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)
        let noteID = NoteID()
        let strandID = StrandID()

        #expect(throws: Work.Error.unknownNoteID(noteID)) { try work.moveNotes([noteID], to: rightHand) }
        #expect(throws: Work.Error.unknownStrandID(strandID)) { try work.moveNotes([], to: strandID) }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) { try work.moveNotes([], to: rightHand) }
    }

    @Test
    func moveNotes_rollAcrossStrands_toAnotherPart_staysOneRoll() throws {
        var work = try renderingWork([rolledAcrossStrandsPart(), rolledAcrossStrandsPart()])
        let destination = try rolledAcrossStrandsPart(in: work, at: 1).strands[0].strandID

        try work.moveNotes(allNoteIDs(of: rolledAcrossStrandsPart(in: work, at: 0)), to: destination)

        #expect(try rolledAcrossStrandsPart(in: work, at: 1).arpeggioGroups == [1, 2])
    }

    @Test
    func moveNotes_toAnotherPart_getsAFreshArpeggioGroup() throws {
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)
        let c5 = try #require(StrandFixture.flute(work).strands[0].noteTable.first)

        try work.moveNotes([c5.noteID], to: rightHand)

        let moved = try #require(StrandFixture.piano(work).strands[0].noteTable.first { $0.noteID == c5.noteID })

        //
        // The piano's own roll is group 1, so the flute's C5 leaves its group for group 2.
        //
        #expect(moved.ornamentation?.arpeggio?.group == ArpeggioGroup(uintValue: 2))
        #expect(StrandFixture.flute(work).strands[0].noteTable.map(\.startPitch) == [.d5])
        #expect(StrandFixture.piano(work).arpeggioGroups.count == 2)
    }

    @Test
    func moveNotes_toTheirOwnStrand_changesNothing() throws {
        var work = slurredViolinWork()
        let (melody, _) = violinStrandIDs(work)
        let notes = violinStrands(work)[0].noteTable
        let start = try #require(notes.first?.noteID)

        try work.moveNotes([start], to: melody)

        #expect(violinStrands(work)[0].noteTable.map(\.noteID) == notes.map(\.noteID))
        #expect(slurMarkers(in: violinStrands(work)[0]) == [[Extra.slurStart.name], [], [Extra.slurEnd.name]])
    }

    @Test
    func moveNotes_withinAPart_keepsIDsAndGroups() throws {
        var work = StrandFixture.work()
        let (_, leftHand) = StrandFixture.hands(work)
        let g4 = try #require(StrandFixture.piano(work).strands[0].noteTable.last)

        try work.moveNotes([g4.noteID], to: leftHand)

        let piano = StrandFixture.piano(work)

        #expect(piano.strands[0].noteTable.map(\.startPitch) == [.e4])
        #expect(piano.strands[1].noteTable.map(\.startPitch) == [.c3, .g4])
        #expect(piano.strands[1].noteTable.last?.noteID == g4.noteID)
        #expect(piano.strands[1].dynamicMap?.map(\.dynamic) == [.f])
        #expect(work.content.invariantError == nil)
    }

    @Test
    func removeNotes_removesFromEveryStrand() throws {
        var work = StrandFixture.work()
        let piano = StrandFixture.piano(work)
        let noteIDs = try Set([#require(piano.strands[0].noteTable.first?.noteID),
                               #require(piano.strands[1].noteTable.first?.noteID)])

        try work.removeNotes(noteIDs)

        #expect(StrandFixture.piano(work).strands.map(\.noteTable.count) == [1, 0])
        #expect(throws: Work.Error.self) { try work.removeNotes(noteIDs) }
    }

    @Test
    func removeNotes_slurEnd_dropsTheSlurStart() throws {
        var work = slurredViolinWork()
        let end = try #require(violinStrands(work)[0].noteTable.last?.noteID)

        try work.removeNotes([end])

        #expect(slurMarkers(in: violinStrands(work)[0]) == [[], []])
    }

    @Test
    func removeNotes_slurMiddle_keepsTheSlur() throws {
        var work = slurredViolinWork()
        let middle = violinStrands(work)[0].noteTable.map(\.noteID)[1]

        try work.removeNotes([middle])

        #expect(slurMarkers(in: violinStrands(work)[0]) == [[Extra.slurStart.name], [Extra.slurEnd.name]])
    }

    @Test
    func splitStrand_acrossASlur_dropsItFromBothStrands() throws {
        var work = slurredViolinWork()
        let (melody, _) = violinStrandIDs(work)
        let scope = try work.scope(matching: Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(2)...scoreTime(2)),
                                   within: Work.Scope(strands: [melody]))
        let newStrand = try work.splitStrand(melody, scope: scope)
        let strands = violinStrands(work)

        #expect(try slurMarkers(in: #require(strands.first { $0.strandID == melody })) == [[], []])
        #expect(try slurMarkers(in: #require(strands.first { $0.strandID == newStrand })) == [[]])
    }

    @Test
    func splitStrand_otherwise_goesAfterAndCopiesOwnTablesAndExtras() throws {
        var work = StrandFixture.work()
        let (rightHand, leftHand) = StrandFixture.hands(work)
        let extras = Extras(elements: [Extra(name: Extra.exportStaff.name, values: [.int(2)])])

        try work.setExtras(extras, ofStrand: leftHand)
        try work.setBalance(-2, ofStrand: leftHand)

        let lower = try work.scope(matching: Work.Scope.Criteria<ScoreTime, Pitch>(timeRange: scoreTime(0)...scoreTime(0)),
                                   within: Work.Scope(strands: [leftHand]))
        let newStrand = try work.splitStrand(leftHand, scope: lower)
        let piano = StrandFixture.piano(work)

        #expect(piano.strandIDs == [rightHand, leftHand, newStrand])
        #expect(piano.strands[2].noteTable.map(\.startPitch) == [.c3])
        #expect(piano.strands[2].dynamicMap?.map(\.dynamic) == [.f])
        #expect(piano.strands[2].extras == extras)
        #expect(piano.strands[2].balance == -2)
        #expect(piano.strands[1].noteTable.isEmpty)
    }

    @Test
    func splitStrand_scopeOutsideTheStrand_throws() throws {
        var work = StrandFixture.work()
        let (rightHand, leftHand) = StrandFixture.hands(work)

        #expect(throws: Work.Error.scopeOutsideStrand(rightHand)) {
            try work.splitStrand(rightHand, scope: Work.Scope(strands: [leftHand]))
        }
        #expect(throws: Work.Error.scopeOutsideStrand(rightHand)) {
            try work.splitStrand(rightHand, scope: Work.Scope(parts: [StrandFixture.fluteID(work)]))
        }
    }

    @Test
    func splitStrand_upperPitches_goAbove() throws {
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)
        let upper = try work.scope(matching: Work.Scope.Criteria<ScoreTime, Pitch>(pitchRange: Pitch.f4...Pitch.c8),
                                   within: Work.Scope(strands: [rightHand]))
        let g4 = try #require(StrandFixture.piano(work).strands[0].noteTable.last?.noteID)
        let newStrand = try work.splitStrand(rightHand, scope: upper)
        let piano = StrandFixture.piano(work)

        #expect(piano.strandIDs.first == newStrand)
        #expect(piano.strands[0].noteTable.map(\.noteID) == [g4])
        #expect(piano.strands[1].noteTable.map(\.startPitch) == [.e4])
    }

    @Test
    func splitStrand_wholePartOfOneStrand_takesEveryNote() throws {
        var work = StrandFixture.work()
        let flute = try #require(StrandFixture.flute(work).strandIDs.first)
        let newStrand = try work.splitStrand(flute, scope: Work.Scope(parts: [StrandFixture.fluteID(work)]))
        let strands = StrandFixture.flute(work).strands

        #expect(Set(strands.map(\.strandID)) == [flute, newStrand])
        #expect(strands.first { $0.strandID == newStrand }?.noteTable.map(\.startPitch) == [.c5, .d5])
        #expect(strands.first { $0.strandID == flute }?.noteTable.isEmpty == true)
    }

    @Test
    func splitStrand_wholePartOfSeveralStrands_throws() throws {
        var work = StrandFixture.work()
        let (rightHand, _) = StrandFixture.hands(work)

        #expect(throws: Work.Error.scopeOutsideStrand(rightHand)) {
            try work.splitStrand(rightHand, scope: Work.Scope(parts: [StrandFixture.pianoID(work)]))
        }
    }
}
