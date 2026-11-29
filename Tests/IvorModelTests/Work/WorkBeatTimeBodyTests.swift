// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkBeatTimeBodyTests {
}

// MARK: -

extension WorkBeatTimeBodyTests {
    @Test
    func beatTimeRange_noNotesIsNil() {
        let body: any Work.BeatTimeBody = Work.BeatBody<Pitch>(parts: [Part(name: "Flute")])

        #expect(body.beatTimeRange == nil)
    }

    @Test
    func beatTimeRange_spansEveryPart() {
        var early = NoteTable<BeatTime, Pitch>()
        var late = NoteTable<BeatTime, Pitch>()

        early.insert(attack: 1, duration: 1, pitch: .c4)
        late.insert(attack: 3, duration: 2, pitch: .e4)

        let body: any Work.BeatTimeBody = Work.BeatBody(parts: [Part(name: "Flute", noteTable: early),
                                                                Part(name: "Oboe", noteTable: late)])

        #expect(body.beatTimeRange == beatTime(1)...beatTime(5))
    }

    @Test
    func beatTimeRange_spansTheNotes() throws {
        var notes = NoteTable<BeatTime, Pitch>()

        notes.insert(attack: 1, duration: 2, pitch: .c4)

        let content = Work.Content.standardBeat([Part(name: "Flute", noteTable: notes)],
                                                TempoMap(),
                                                MeterTable(),
                                                KeyTable())
        let body = try #require(content.body as? any Work.BeatTimeBody)

        #expect(body.beatTimeRange == beatTime(1)...beatTime(3))
    }
}
