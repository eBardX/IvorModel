// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkScoreBodyTests {
}

// MARK: -

extension WorkScoreBodyTests {
    @Test
    func conformance_scoreTimeBodyOnly() {
        let content = Work.Content.keyboardScore([], TempoMap(), MeterTable(), KeyTable())

        #expect(content.body is any Work.ScoreTimeBody)
        #expect(!(content.body is any Work.WallTimeBody))
    }

    @Test
    func init_defaults() {
        let body = Work.ScoreBody<Pitch>()

        #expect(body.parts.isEmpty)
        #expect(body.tempoMap.isEmpty)
        #expect(body.meterTable.isEmpty)
        #expect(body.keyTable.isEmpty)
    }

    @Test
    func init_storesItsParts() {
        let part = Part<ScoreTime, Pitch>(name: "Flute")
        let body = Work.ScoreBody(parts: [part])

        #expect(body.parts.map(\.partID) == [part.partID])
    }

    @Test
    func tables_readThroughTheExistential() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        let keyTable = try makeKeyTable([(0, 2)])
        let content = Work.Content.standardScore([], TempoMap(), meterTable, keyTable)
        let body = try #require(content.body as? any Work.ScoreTimeBody)

        #expect(body.meterTable == meterTable)
        #expect(body.keyTable == keyTable)
    }

    @Test
    func timeBasis_isScore() {
        #expect(Work.ScoreBody<NoteNumber>.timeBasis == .score)
    }
}
