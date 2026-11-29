// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkWallTimeBodyTests {
}

// MARK: -

extension WorkWallTimeBodyTests {
    @Test
    func wallTimeRange_noNotesIsNil() {
        let body: any Work.WallTimeBody = Work.WallBody<Pitch>(parts: [Part(name: "Flute")])

        #expect(body.wallTimeRange == nil)
    }

    @Test
    func wallTimeRange_spansEveryPart() {
        var early = NoteTable<WallTime, Pitch>()
        var late = NoteTable<WallTime, Pitch>()

        early.insert(attack: wallTime(250), duration: wallDuration(500), pitch: .c4)
        late.insert(attack: wallTime(1_000), duration: wallDuration(1_000), pitch: .e4)

        let body: any Work.WallTimeBody = Work.WallBody(parts: [Part(name: "Flute", noteTable: early),
                                                                Part(name: "Oboe", noteTable: late)])

        #expect(body.wallTimeRange == wallTime(250)...wallTime(2_000))
    }
}
