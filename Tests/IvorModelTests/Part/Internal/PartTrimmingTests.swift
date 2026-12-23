// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct PartTrimmingTests {
}

// MARK: -

extension PartTrimmingTests {
    @Test
    func trimmingTables_dropsPedalsWithNothingWithin() {
        var part = Part<ScoreTime, Pitch>(name: "Piano")

        part.pedals[.sustain] = makeRepedaledPedalTable()

        #expect(part.trimmingTables(to: 6...7).pedals.isEmpty)
    }

    @Test
    func trimmingTables_leavesTheNotesAndIdentities() {
        let piano = StrandFixture.piano(StrandFixture.work())
        let trimmed = piano.trimmingTables(to: 1...2)

        #expect(trimmed.partID == piano.partID)
        #expect(trimmed.strandIDs == piano.strandIDs)
        #expect(trimmed.noteIDs == piano.noteIDs)
    }

    @Test
    func trimmingTables_trimsEveryTable() {
        var part = Part<ScoreTime, Pitch>(name: "Harp",
                                          strands: [Strand(), Strand()])

        part.dynamicMap.insert(time: 0, dynamic: .f)
        part.harpMuffles.insert(time: 0, muffle: .all)
        part.harpMuffles.insert(time: 2, muffle: .all)
        part.harpPedals = HarpPedalFixture.makeTable()
        part.instrumentTable.insert(time: 0, instrumentID: Fixtures.flute)
        part.markTable.insert(time: 0, mark: .caesura(nil))
        part.markTable.insert(time: 2, mark: .caesura(nil))
        part.panMap.insert(time: 0, pan: Fixtures.leftPan)
        part.pedals[.sustain] = makeRepedaledPedalTable()
        part.strands[1].dynamicMap = DynamicMap()
        part.strands[1].dynamicMap?.insert(time: 0, dynamic: .p)
        part.strands[1].instrumentTable = InstrumentTable()
        part.strands[1].instrumentTable?.insert(time: 0, instrumentID: Fixtures.oboe)

        let trimmed = part.trimmingTables(to: 1...2)

        #expect(trimmed.dynamicMap.map(\.time) == [1])
        #expect(trimmed.harpMuffles.map(\.time) == [2])
        #expect(trimmed.harpPedals.map(\.time) == [1, 2])
        #expect(trimmed.instrumentTable.map(\.time) == [1])
        #expect(trimmed.markTable.map(\.time) == [2])
        #expect(trimmed.panMap.map(\.time) == [1])
        #expect(trimmed.pedals[.sustain]?.map(\.time) == [1, 3])
        #expect(trimmed.strands[0].dynamicMap == nil)
        #expect(trimmed.strands[0].instrumentTable == nil)
        #expect(trimmed.strands[1].dynamicMap?.map(\.time) == [1])
        #expect(trimmed.strands[1].dynamicMap?.map(\.dynamic) == [.p])
        #expect(trimmed.strands[1].instrumentTable?.map(\.time) == [1])
        #expect(trimmed.strands[1].instrumentTable?.map(\.instrumentID) == [Fixtures.oboe])
    }
}
