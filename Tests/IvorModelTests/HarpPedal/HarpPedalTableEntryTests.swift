// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct HarpPedalTableEntryTests {
}

// MARK: -

extension HarpPedalTableEntryTests {
    @Test
    func equality() {
        let stored = HarpPedalTable<BeatTime>.StoredEntry(time: 2,
                                                          pedals: HarpPedalFixture.fSharp,
                                                          extras: nil)

        let entry = HarpPedalTable<BeatTime>.Entry(stored)

        #expect(entry == HarpPedalTable<BeatTime>.Entry(stored))
    }

    @Test
    func inequality_differentIdentities() {
        let first = HarpPedalTable<BeatTime>.StoredEntry(time: 2,
                                                         pedals: HarpPedalFixture.fSharp,
                                                         extras: nil)
        let second = HarpPedalTable<BeatTime>.StoredEntry(time: 2,
                                                          pedals: HarpPedalFixture.fSharp,
                                                          extras: nil)

        #expect(HarpPedalTable<BeatTime>.Entry(first) != HarpPedalTable<BeatTime>.Entry(second))
    }

    @Test
    func init_copiesStoredEntry() {
        let stored = HarpPedalTable<BeatTime>.StoredEntry(time: 2,
                                                          pedals: HarpPedalFixture.fSharp,
                                                          extras: HarpPedalFixture.extras)
        let entry = HarpPedalTable<BeatTime>.Entry(stored)

        #expect(entry.entryID == stored.entryID)
        #expect(entry.extras == HarpPedalFixture.extras)
        #expect(entry.pedals == HarpPedalFixture.fSharp)
        #expect(entry.time == 2)
    }

    @Test
    func init_noExtras() {
        let stored = HarpPedalTable<BeatTime>.StoredEntry(time: 0,
                                                          pedals: .allNatural,
                                                          extras: nil)

        #expect(HarpPedalTable<BeatTime>.Entry(stored).extras == nil)
    }

    @Test
    func subscript_position_matchesTable() {
        let table = HarpPedalFixture.makeTable()
        let entry = table[table.index(after: table.startIndex)]

        #expect(entry.pedals == HarpPedalFixture.fSharp)
        #expect(entry.time == 2)
    }
}
