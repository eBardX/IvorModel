// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkBracketsTests {
}

// MARK: -

extension WorkBracketsTests {
    @Test
    func bracketChords_bracketsEachChord_acrossStrands() throws {
        var work = try renderingWork([renderingStrandedPart([[quarterNote(0, .g4), quarterNote(1, .c5), quarterNote(1, .e5)],
                                                             [quarterNote(0, .c4), quarterNote(2, .c4)]])])

        #expect(try work.bracketChords(allNoteIDs(work)) == 2)
        #expect(try bracketGroups(in: work) == [[1, 2, 2], [1, nil]])
    }

    @Test
    func bracketChords_leavesARolledChordAlone() throws {
        var work = try renderingWork([renderingPart([quarterNote(0, .c4), WrittenNote(0, frac(1, 4), .e4, rollOrnamentation())])])

        #expect(try work.bracketChords(allNoteIDs(work)) == 0)
        #expect(try bracketGroups(in: work) == [[nil, nil]])
    }

    @Test
    func bracketChords_leavesNotesThatMakeNoChordAlone() throws {
        var work = try renderingWork([renderingPart([quarterNote(0, .c4), quarterNote(0, .c4), quarterNote(1, .e4)])])

        #expect(try work.bracketChords(allNoteIDs(work)) == 0)
        #expect(try bracketGroups(in: work) == [[nil, nil, nil]])
    }

    @Test
    func bracketChords_locked_throws() throws {
        var work = try renderingWork([renderingPart([quarterNote(0, .c4), quarterNote(0, .e4)])])

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) { try work.bracketChords([]) }
        #expect(throws: Work.Error.workIsLocked) { try work.removeBrackets(from: []) }
    }

    @Test
    func bracketChords_replacesTheBracketTheyWereUnder() throws {
        var work = try bracketedWork()

        #expect(try work.bracketChords(allNoteIDs(work)) == 1)
        #expect(try bracketGroups(in: work) == [[2, 2]])
    }

    @Test
    func removeBrackets_takesTheWholeBracket_andKeepsOtherExtras() throws {
        var work = try renderingWork([renderingPart([WrittenNote(0, frac(1, 4), .c4, extras: Extras(elements: [.accent])),
                                                     quarterNote(0, .e4),
                                                     quarterNote(1, .c4),
                                                     quarterNote(1, .e4)])])

        try work.bracketChords(allNoteIDs(work))

        let first = try #require(firstScorePart(of: work).strands[0].noteTable.first { $0.extras?.elements.contains(.accent) == true })

        #expect(try work.removeBrackets(from: [first.noteID]) == 1)
        #expect(try bracketGroups(in: work) == [[nil, nil, 2, 2]])
        #expect(try firstScorePart(of: work).strands[0].noteTable.first { $0.noteID == first.noteID }?.extras == Extras(elements: [.accent]))
        #expect(try firstScorePart(of: work).strands[0].noteTable.count { $0.extras == nil } == 1)
        #expect(try work.removeBrackets(from: [first.noteID]) == 0)
    }

    @Test
    func unknownNote_throws() throws {
        var work = try bracketedWork()
        let unknown = NoteID()

        #expect(throws: Work.Error.unknownNoteID(unknown)) { try work.bracketChords([unknown]) }
        #expect(throws: Work.Error.unknownNoteID(unknown)) { try work.removeBrackets(from: [unknown]) }
        #expect(try bracketGroups(in: work) == [[1, 1]])
    }
}
