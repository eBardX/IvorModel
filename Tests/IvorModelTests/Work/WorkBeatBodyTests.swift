// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkBeatBodyTests {
}

// MARK: -

extension WorkBeatBodyTests {
    @Test
    func conformance_beatTimeBodyOnly() {
        let content = Work.Content.keyboardBeat([], TempoMap(), MeterTable(), KeyTable())

        #expect(content.body is any Work.BeatTimeBody)
        #expect(!(content.body is any Work.WallTimeBody))
    }

    @Test
    func init_defaults() {
        let body = Work.BeatBody<Pitch>()

        #expect(body.parts.isEmpty)
        #expect(body.tempoMap.isEmpty)
        #expect(body.meterTable.isEmpty)
        #expect(body.keyTable.isEmpty)
    }

    @Test
    func init_storesItsParts() {
        let part = Part<BeatTime, Pitch>(name: "Flute")
        let body = Work.BeatBody(parts: [part])

        #expect(body.parts.map(\.partID) == [part.partID])
    }

    @Test
    func tables_readThroughTheExistential() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        let keyTable = try makeKeyTable([(0, 2)])
        let content = Work.Content.standardBeat([], TempoMap(), meterTable, keyTable)
        let body = try #require(content.body as? any Work.BeatTimeBody)

        #expect(body.meterTable == meterTable)
        #expect(body.keyTable == keyTable)
    }

    @Test
    func timeBasis_isBeat() {
        #expect(Work.BeatBody<NoteNumber>.timeBasis == .beat)
    }
}
