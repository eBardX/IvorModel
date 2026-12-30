// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct MeterTableStoredEntryTests {
}

// MARK: -

extension MeterTableStoredEntryTests {
    @Test
    func codable_extended() throws {
        let original = MeterTable.StoredEntry(scoreTime: 1,
                                              meter: meter("3/4"),
                                              customPulse: nil,
                                              extras: makeChannelExtras(2))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(MeterTable.StoredEntry.self,
                                               from: data)

        #expect(decoded == original)
        #expect(decoded.extras == makeChannelExtras(2))
    }

    @Test
    func codable_pulsed_withExtras() throws {
        let original = MeterTable.StoredEntry(scoreTime: 1,
                                              meter: meter("7/8"),
                                              customPulse: Fixtures.pulse223,
                                              extras: makeChannelExtras(2))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(MeterTable.StoredEntry.self,
                                               from: data)

        #expect(decoded == original)
        #expect(decoded.customPulse == Fixtures.pulse223)
        #expect(decoded.extras == makeChannelExtras(2))
    }

    @Test
    func codable_pulsed_withoutExtras_encodesNullForThem() throws {
        let original = MeterTable.StoredEntry(scoreTime: 1,
                                              meter: meter("7/8"),
                                              customPulse: Fixtures.pulse223,
                                              extras: nil)
        let data = try JSONEncoder().encode(original)

        #expect(String(data: data, encoding: .utf8) == #"["1","7\/8",null,["1\/4","1\/4","3\/8"]]"#)
        #expect(try JSONDecoder().decode(MeterTable.StoredEntry.self, from: data) == original)
    }

    @Test
    func codable_simple_encodesScoreTimeAndMeter() throws {
        let original = MeterTable.StoredEntry(scoreTime: 1,
                                              meter: meter("3/4"),
                                              customPulse: nil,
                                              extras: nil)
        let data = try JSONEncoder().encode(original)

        #expect(String(data: data, encoding: .utf8) == #"["1","3\/4"]"#)
    }

    @Test
    func decode_assignsFreshIdentity() throws {
        let original = MeterTable.StoredEntry(scoreTime: 1,
                                              meter: meter("3/4"),
                                              customPulse: nil,
                                              extras: nil)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(MeterTable.StoredEntry.self,
                                               from: data)

        #expect(decoded.entryID != original.entryID)
    }

    @Test
    func equality_ignoresIdentity() {
        let entry1 = MeterTable.StoredEntry(scoreTime: 1,
                                            meter: meter("3/4"),
                                            customPulse: nil,
                                            extras: nil)
        let entry2 = MeterTable.StoredEntry(scoreTime: 1,
                                            meter: meter("3/4"),
                                            customPulse: nil,
                                            extras: nil)

        #expect(entry1.entryID != entry2.entryID)
        #expect(entry1 == entry2)
    }

    @Test
    func inequality() {
        let entry = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("3/4"),
                                           customPulse: nil,
                                           extras: nil)

        #expect(entry != MeterTable.StoredEntry(scoreTime: 2, meter: meter("3/4"), customPulse: nil, extras: nil))
        #expect(entry != MeterTable.StoredEntry(scoreTime: 1, meter: meter("2/4"), customPulse: nil, extras: nil))
        #expect(entry != MeterTable.StoredEntry(scoreTime: 1, meter: meter("3/4"), customPulse: nil, extras: makeChannelExtras(1)))
    }

    @Test
    func inequality_differentPulse() {
        let entry = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("7/8"),
                                           customPulse: Fixtures.pulse223,
                                           extras: nil)
        let other = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("7/8"),
                                           customPulse: Fixtures.pulse322,
                                           extras: nil)
        let plain = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("7/8"),
                                           customPulse: nil,
                                           extras: nil)

        #expect(entry != other)
        #expect(entry != plain)
    }

    @Test
    func init_customPulseAndEmptyExtras_hasNilExtras() {
        let entry = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("7/8"),
                                           customPulse: Fixtures.pulse223,
                                           extras: Extras(elements: []))

        #expect(entry.customPulse == Fixtures.pulse223)
        #expect(entry.extras == nil)
    }

    @Test
    func init_emptyExtras_isSimple() {
        let entry = MeterTable.StoredEntry(scoreTime: 0,
                                           meter: .free,
                                           customPulse: nil,
                                           extras: Extras(elements: []))

        #expect(entry.extras == nil)
    }

    @Test
    func init_keepsEntryID() {
        let entryID = EntryID()
        let entry = MeterTable.StoredEntry(entryID: entryID,
                                           scoreTime: 0,
                                           meter: .free,
                                           customPulse: nil,
                                           extras: nil)

        #expect(entry.entryID == entryID)
    }

    @Test
    func init_withExtras_isExtended() {
        let entry = MeterTable.StoredEntry(scoreTime: 2,
                                           meter: meter("6/8"),
                                           customPulse: nil,
                                           extras: makeChannelExtras(4))

        #expect(entry.scoreTime == 2)
        #expect(entry.extras == makeChannelExtras(4))
        #expect(entry.meter == meter("6/8"))
    }

    @Test
    func moved_keepsIdentityMeterAndExtras() {
        let entry = MeterTable.StoredEntry(scoreTime: 2,
                                           meter: meter("6/8"),
                                           customPulse: nil,
                                           extras: makeChannelExtras(4))
        let moved = entry.moved(to: 5)

        #expect(moved.scoreTime == 5)
        #expect(moved.entryID == entry.entryID)
        #expect(moved.extras == entry.extras)
        #expect(moved.meter == entry.meter)
    }

    @Test
    func moved_keepsThePulse() {
        let entry = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("7/8"),
                                           customPulse: Fixtures.pulse223,
                                           extras: makeChannelExtras(4))
        let moved = entry.moved(to: 5)

        #expect(moved.scoreTime == 5)
        #expect(moved.entryID == entry.entryID)
        #expect(moved.meter == entry.meter)
        #expect(moved.customPulse == Fixtures.pulse223)
        #expect(moved.extras == entry.extras)
    }

    @Test
    func pulse_isCustomOrTheMeters() {
        let pulsed = MeterTable.StoredEntry(scoreTime: 1,
                                            meter: meter("7/8"),
                                            customPulse: Fixtures.pulse223,
                                            extras: nil)
        let plain = MeterTable.StoredEntry(scoreTime: 1,
                                           meter: meter("7/8"),
                                           customPulse: nil,
                                           extras: nil)

        #expect(pulsed.pulse == Fixtures.pulse223)
        #expect(plain.pulse == meter("7/8").pulse)
    }
}
