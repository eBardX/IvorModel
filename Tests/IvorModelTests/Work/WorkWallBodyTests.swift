// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkWallBodyTests {
}

// MARK: -

extension WorkWallBodyTests {
    @Test
    func conformance_wallTimeBodyOnly() throws {
        var notes = NoteTable<WallTime, Pitch>()

        notes.insert(attack: wallTime(500), duration: wallDuration(1_000), pitch: .c4)

        let content = Work.Content.standardWall([Part(name: "Flute", noteTable: notes)], KeyTable())
        let body = try #require(content.body as? any Work.WallTimeBody)

        #expect(!(content.body is any Work.ScoreTimeBody))
        #expect(body.wallTimeRange == wallTime(500)...wallTime(1_500))
    }

    @Test
    func init_defaults() {
        #expect(Work.WallBody<Pitch>().parts.isEmpty)
    }

    @Test
    func init_storesItsParts() {
        let part = Part<WallTime, Frequency>(name: "Violin")
        let body = Work.WallBody(parts: [part])

        #expect(body.parts.map(\.partID) == [part.partID])
    }

    @Test
    func timeBasis_isWall() {
        #expect(Work.WallBody<NoteNumber>.timeBasis == .wall)
    }
}
