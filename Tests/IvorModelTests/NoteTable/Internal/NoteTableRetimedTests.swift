// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing

struct NoteTableRetimedTests {
}

// MARK: -

extension NoteTableRetimedTests {
    @Test
    func retimed_keepsThePitchTypeAndTakesTheNewTimeType() {
        #expect(ScoreNotes.Retimed<WallTime>.self == NoteTable<WallTime, Pitch>.self)
        #expect(NoteTable<WallTime, NoteNumber>.Retimed<ScoreTime>.self == NoteTable<ScoreTime, NoteNumber>.self)
    }
}
