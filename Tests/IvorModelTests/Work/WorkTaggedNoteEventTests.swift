// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkTaggedNoteEventTests {
}

// MARK: -

extension WorkTaggedNoteEventTests {
    @Test
    func equality() {
        let partID = PartID()
        let noteEvent = NoteEvent<ScoreTime, Pitch>(pitches: [.c4], duration: 1)
        let tagged1 = Work.TaggedNoteEvent(partID: partID, attack: ScoreTime(0), noteEvent: noteEvent)
        let tagged2 = Work.TaggedNoteEvent(partID: partID, attack: ScoreTime(0), noteEvent: noteEvent)
        let tagged3 = Work.TaggedNoteEvent(partID: PartID(), attack: ScoreTime(0), noteEvent: noteEvent)

        #expect(tagged1 == tagged2)
        #expect(tagged1 != tagged3)
    }

    @Test
    func init_storesFields() {
        let partID = PartID()
        let noteEvent = NoteEvent<ScoreTime, Pitch>(pitches: [.c4], duration: 1)
        let tagged = Work.TaggedNoteEvent(partID: partID, attack: ScoreTime(2), noteEvent: noteEvent)

        #expect(tagged.partID == partID)
        #expect(tagged.attack == ScoreTime(2))
        #expect(tagged.noteEvent == noteEvent)
    }
}
