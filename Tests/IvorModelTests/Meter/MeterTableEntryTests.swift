// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct MeterTableEntryTests {
}

// MARK: -

extension MeterTableEntryTests {
    @Test
    func collection_yieldsInsertedEntry() throws {
        var table = MeterTable()

        let entryID = try table.insert(scoreTime: 2,
                                       meter: meter("3/4"),
                                       extras: makeChannelExtras(3))

        let entry = try #require(table.first)

        #expect(entry.scoreTime == 2)
        #expect(entry.entryID == entryID)
        #expect(entry.extras == makeChannelExtras(3))
        #expect(entry.meter == meter("3/4"))
    }

    @Test
    func equality() {
        let stored = MeterTable.StoredEntry(scoreTime: 1,
                                            meter: meter("4/4"),
                                            customPulse: nil,
                                            extras: nil)

        #expect(MeterTable.Entry(stored) == MeterTable.Entry(stored)) // swiftlint:disable:this identical_operands
    }

    @Test
    func inequality_differentEntryID() {
        let stored1 = MeterTable.StoredEntry(scoreTime: 1,
                                             meter: meter("4/4"),
                                             customPulse: nil,
                                             extras: nil)
        let stored2 = MeterTable.StoredEntry(scoreTime: 1,
                                             meter: meter("4/4"),
                                             customPulse: nil,
                                             extras: nil)

        #expect(MeterTable.Entry(stored1) != MeterTable.Entry(stored2))
    }

    @Test
    func init_copiesStoredEntry() {
        let entryID = EntryID()
        let stored = MeterTable.StoredEntry(entryID: entryID,
                                            scoreTime: 3,
                                            meter: meter("6/8"),
                                            customPulse: nil,
                                            extras: makeChannelExtras(1))
        let entry = MeterTable.Entry(stored)

        #expect(entry.scoreTime == 3)
        #expect(entry.entryID == entryID)
        #expect(entry.extras == makeChannelExtras(1))
        #expect(entry.meter == meter("6/8"))
    }

    @Test
    func init_withoutExtras_hasNilExtras() {
        let stored = MeterTable.StoredEntry(scoreTime: 0,
                                            meter: .free,
                                            customPulse: nil,
                                            extras: nil)

        #expect(MeterTable.Entry(stored).extras == nil)
    }

    @Test
    func pulse_isCustomOrTheMeters() throws {
        let pulsed = try #require(makePulsedMeterTable("7/8", Fixtures.pulse223).first)
        let plain = try #require(makePulsedMeterTable("7/8", nil).first)
        let free = try #require(makePulsedMeterTable("free", nil).first)

        #expect(pulsed.customPulse == Fixtures.pulse223)
        #expect(pulsed.pulse == Fixtures.pulse223)
        #expect(plain.customPulse == nil)
        #expect(plain.pulse == meter("7/8").pulse)
        #expect(free.pulse.isEmpty)
    }
}
