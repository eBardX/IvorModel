// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkScoreTimeBodyTests {
}

// MARK: -

extension WorkScoreTimeBodyTests {
    @Test
    func scoreTimeRange_noNotesIsNil() {
        let body: any Work.ScoreTimeBody = Work.ScoreBody<Pitch>(parts: [Part(name: "Flute")])

        #expect(body.scoreTimeRange == nil)
    }

    @Test
    func scoreTimeRange_spansEveryPart() {
        var early = NoteTable<ScoreTime, Pitch>()
        var late = NoteTable<ScoreTime, Pitch>()

        early.insert(attack: 1, duration: 1, pitch: .c4)
        late.insert(attack: 3, duration: 2, pitch: .e4)

        let body: any Work.ScoreTimeBody = Work.ScoreBody(parts: [Part(name: "Flute", noteTable: early),
                                                                  Part(name: "Oboe", noteTable: late)])

        #expect(body.scoreTimeRange == scoreTime(1)...scoreTime(5))
    }

    @Test
    func scoreTimeRange_spansTheNotes() throws {
        var notes = NoteTable<ScoreTime, Pitch>()

        notes.insert(attack: 1, duration: 2, pitch: .c4)

        let content = Work.Content.standardScore([Part(name: "Flute", noteTable: notes)],
                                                 TempoMap(),
                                                 MeterTable(),
                                                 KeyTable())
        let body = try #require(content.body as? any Work.ScoreTimeBody)

        #expect(body.scoreTimeRange == scoreTime(1)...scoreTime(3))
    }
}
