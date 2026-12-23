// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct PartInstrumentsTests {
}

// MARK: -

extension PartInstrumentsTests {
    @Test
    func instrumentIDs_emptyTables_resolvesToDefault() {
        let part = Part<ScoreTime, Pitch>(name: "Winds")

        #expect(part.instrumentIDs(resolvingGapsTo: Fixtures.vanilla) == [Fixtures.vanilla])
    }

    @Test
    func instrumentIDs_ignoresPartTableNoStrandUses() {
        var partTable = InstrumentTable<ScoreTime>()
        var strandTable = InstrumentTable<ScoreTime>()

        partTable.insert(time: 0, instrumentID: instrumentID("Guitar"))
        strandTable.insert(time: 0, instrumentID: Fixtures.oboe)

        let part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A", instrumentTable: strandTable)],
                                          instrumentTable: partTable)

        #expect(part.instrumentIDs(resolvingGapsTo: Fixtures.vanilla) == [Fixtures.oboe])
    }

    @Test
    func instrumentIDs_usesEachStrandsTableInStrandOrder() {
        var partTable = InstrumentTable<ScoreTime>()
        var strandTable = InstrumentTable<ScoreTime>()

        partTable.insert(time: 1, instrumentID: Fixtures.flute)
        strandTable.insert(time: 0, instrumentID: Fixtures.oboe)
        strandTable.insert(time: 2, instrumentID: Fixtures.flute)

        let part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A"),
                                                    Strand(name: "B", instrumentTable: strandTable)],
                                          instrumentTable: partTable)

        #expect(part.instrumentIDs(resolvingGapsTo: Fixtures.vanilla) == [Fixtures.vanilla, Fixtures.flute, Fixtures.oboe])
    }

    @Test
    func referencedInstrumentIDs_empty() {
        let part = Part<ScoreTime, Pitch>(name: "Winds")

        #expect(part.referencedInstrumentIDs.isEmpty)
    }

    @Test
    func referencedInstrumentIDs_partTableThenStrandTables() {
        var partTable = InstrumentTable<ScoreTime>()
        var strandTable1 = InstrumentTable<ScoreTime>()
        var strandTable2 = InstrumentTable<ScoreTime>()

        partTable.insert(time: 0, instrumentID: Fixtures.flute)
        partTable.insert(time: 1, instrumentID: nil)
        partTable.insert(time: 2, instrumentID: Fixtures.oboe)
        strandTable1.insert(time: 0, instrumentID: Fixtures.oboe)
        strandTable1.insert(time: 1, instrumentID: instrumentID("Guitar"))
        strandTable2.insert(time: 0, instrumentID: instrumentID("Piano"))

        let part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A", instrumentTable: strandTable1),
                                                    Strand(name: "B"),
                                                    Strand(name: "C", instrumentTable: strandTable2)],
                                          instrumentTable: partTable)

        #expect(part.referencedInstrumentIDs == [Fixtures.flute,
                                                 Fixtures.oboe,
                                                 instrumentID("Guitar"),
                                                 instrumentID("Piano")])
    }

    @Test
    func referencedInstrumentIDs_skipsGaps() {
        var partTable = InstrumentTable<ScoreTime>()

        partTable.insert(time: 1, instrumentID: nil)

        let part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A")],
                                          instrumentTable: partTable)

        #expect(part.referencedInstrumentIDs.isEmpty)
    }

    @Test
    func replaceInstrumentID_leavesStrandWithoutTableAlone() {
        var partTable = InstrumentTable<ScoreTime>()

        partTable.insert(time: 0, instrumentID: Fixtures.flute)

        var part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A")],
                                          instrumentTable: partTable)

        part.replaceInstrumentID(Fixtures.flute, with: Fixtures.oboe)

        #expect(part.instrumentTable.map(\.instrumentID) == [Fixtures.oboe])
        #expect(part.strands[0].instrumentTable == nil)
    }

    @Test
    func replaceInstrumentID_reachesPartAndStrandTables() {
        var partTable = InstrumentTable<ScoreTime>()
        var strandTable = InstrumentTable<ScoreTime>()

        partTable.insert(time: 0, instrumentID: Fixtures.flute)
        partTable.insert(time: 1, instrumentID: Fixtures.oboe)
        strandTable.insert(time: 0, instrumentID: Fixtures.oboe)
        strandTable.insert(time: 1, instrumentID: Fixtures.flute)

        var part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A", instrumentTable: strandTable)],
                                          instrumentTable: partTable)

        part.replaceInstrumentID(Fixtures.flute, with: instrumentID("Piccolo"))

        #expect(part.instrumentTable.map(\.instrumentID) == [instrumentID("Piccolo"), Fixtures.oboe])
        #expect(part.strands[0].instrumentTable?.map(\.instrumentID) == [Fixtures.oboe, instrumentID("Piccolo")])
    }

    @Test
    func replaceInstrumentID_withNil_leavesGap() {
        var partTable = InstrumentTable<ScoreTime>()

        partTable.insert(time: 0, instrumentID: Fixtures.oboe)
        partTable.insert(time: 1, instrumentID: Fixtures.flute)

        var part = Part<ScoreTime, Pitch>(name: "Winds",
                                          strands: [Strand(name: "A")],
                                          instrumentTable: partTable)

        part.replaceInstrumentID(Fixtures.flute, with: nil)

        #expect(part.instrumentTable.map(\.instrumentID) == [Fixtures.oboe, nil])
        #expect(part.referencedInstrumentIDs == [Fixtures.oboe])
    }
}
