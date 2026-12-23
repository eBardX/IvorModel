// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct NoteTablePitchSetTests {
}

// MARK: -

extension NoteTablePitchSetTests {
    @Test
    func isPitchSet_duplicates() {
        #expect(!ScoreNotes.isPitchSet([.c4, .c4]))
    }

    @Test
    func isPitchSet_empty() {
        #expect(!ScoreNotes.isPitchSet([]))
    }

    @Test
    func isPitchSet_single() {
        #expect(ScoreNotes.isPitchSet([.c4]))
    }

    @Test
    func isPitchSet_sortedAscending() {
        #expect(ScoreNotes.isPitchSet([.c4, .e4, .g4]))
    }

    @Test
    func isPitchSet_unsorted() {
        #expect(!ScoreNotes.isPitchSet([.e4, .c4]))
    }

    @Test
    func pitchSet_empty() {
        #expect(ScoreNotes.pitchSet([]).isEmpty)
    }

    @Test
    func pitchSet_isAlwaysAPitchSetWhenNonEmpty() {
        #expect(ScoreNotes.isPitchSet(ScoreNotes.pitchSet([.g4, .c4, .g4, .e4])))
    }

    @Test
    func pitchSet_sortsAndRemovesDuplicates() {
        #expect(ScoreNotes.pitchSet([.g4, .c4, .g4, .e4]) == [.c4, .e4, .g4])
    }
}
