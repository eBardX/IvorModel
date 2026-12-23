// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing

struct NoteTableIndexTests {
}

// MARK: -

extension NoteTableIndexTests {
    @Test
    func comparable() {
        #expect(NoteTable<ScoreTime, Pitch>.Index(0) < NoteTable<ScoreTime, Pitch>.Index(1))
        #expect(!(NoteTable<ScoreTime, Pitch>.Index(1) < NoteTable<ScoreTime, Pitch>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(NoteTable<ScoreTime, Pitch>.Index(2) < NoteTable<ScoreTime, Pitch>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(NoteTable<ScoreTime, Pitch>.Index(3) == NoteTable<ScoreTime, Pitch>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [NoteTable<ScoreTime, Pitch>.Index(0),
                            NoteTable<ScoreTime, Pitch>.Index(0),
                            NoteTable<ScoreTime, Pitch>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(NoteTable<ScoreTime, Pitch>.Index(3) != NoteTable<ScoreTime, Pitch>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(NoteTable<ScoreTime, Pitch>.Index(5).offset == 5)
    }
}
