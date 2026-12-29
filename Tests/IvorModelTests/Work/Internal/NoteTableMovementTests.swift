// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct NoteTableMovementTests {
}

// MARK: -

extension NoteTableMovementTests {
    @Test
    func movement_empty_isNil() throws {
        let table = try standardScoreNoteTable(of: makeMelodyWork([.c4, .e4]))

        #expect(table.movement(from: ScoreNotes()) == nil)
        #expect(ScoreNotes().movement(from: table) == nil)
    }

    @Test
    func movement_moved() throws {
        let original = try standardScoreNoteTable(of: makeNamedStandardScoreWork("Tune", [(4, 1, .c4), (5, 2, .e4), (7, 1, .g4)]))

        for offset in [scoreOffset(3, .forward), scoreOffset(4, .backward)] {
            var moved = original

            try moved.move(by: offset)

            #expect(moved.movement(from: original) == offset)
        }
    }

    @Test
    func movement_movedAndTransposed() throws {
        let original = try standardScoreNoteTable(of: makeMelodyWork([.c4, .e4, .g4, .c4]))
        var moved = original

        try moved.move(by: scoreOffset(3, .forward))
        try moved.transpose(by: DirectedInterval(interval: .major2, direction: .ascending))

        #expect(moved.movement(from: original) == scoreOffset(3, .forward))
    }

    @Test
    func movement_movedWithOpeningNotesChanged() throws {
        let original = try standardScoreNoteTable(of: makeNamedStandardScoreWork("Tune", Fixtures.seedMelody))
        var removed = original

        try removed.move(by: scoreOffset(3, .forward))

        var added = removed

        for noteID in removed.map(\.noteID).prefix(2) {
            _ = removed.remove(noteID: noteID)
        }

        added.insert(attack: 0, duration: 1, pitch: .b3)
        added.insert(attack: 1, duration: 1, pitch: .b3)

        #expect(removed.movement(from: original) == scoreOffset(3, .forward))
        #expect(added.movement(from: original) == scoreOffset(3, .forward))
    }

    @Test
    func movement_nothingInCommon_isNone() throws {
        let original = try standardScoreNoteTable(of: makeNamedStandardScoreWork("Tune", [(0, 1, .c4)]))
        let other = try standardScoreNoteTable(of: makeNamedStandardScoreWork("Other", [(5, 2, .c4)]))

        #expect(other.movement(from: original) == scoreOffset(0, .same))
    }

    @Test
    func movement_unmoved_isNone() throws {
        let table = try standardScoreNoteTable(of: makeMelodyWork([.c4, .c4, .c4, .c4]))

        #expect(table.movement(from: table) == scoreOffset(0, .same))
    }
}
