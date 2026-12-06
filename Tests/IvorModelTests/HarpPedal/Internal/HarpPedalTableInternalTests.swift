// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct HarpPedalTableInternalTests {
}

// MARK: -

extension HarpPedalTableInternalTests {
    private typealias TableSB = HarpPedalTable<BeatTime>

    @Test
    func mapTimes_collidingKeepsLater() {
        let table = HarpPedalFixture.makeTable()
        let mapped = table.mapTimes { _ in BeatTime(1) }

        #expect(mapped.map(\.time) == [1])
        #expect(mapped.first?.pedals == HarpPedalFixture.bFlat)
    }

    @Test
    func mapTimes_convertsTimes() {
        let table = HarpPedalFixture.makeTable()
        let wallTimes: [BeatTime: WallTime] = [0: WallTime(0),
                                               2: WallTime(1_000_000),
                                               4: WallTime(2_500_000)]
        let mapped = table.mapTimes { wallTimes[$0] ?? WallTime(0) }

        #expect(mapped.map(\.time) == [WallTime(0), WallTime(1_000_000), WallTime(2_500_000)])
        #expect(mapped.map(\.pedals) == table.map(\.pedals))
    }

    @Test
    func resolved_keepsLastAtEachTime() {
        let first = TableSB.StoredEntry(time: 2, pedals: .allNatural, extras: nil)
        let second = TableSB.StoredEntry(time: 0, pedals: HarpPedalFixture.bFlat, extras: nil)
        let third = TableSB.StoredEntry(time: 2, pedals: HarpPedalFixture.fSharp, extras: nil)
        let resolved = TableSB.resolved([first, second, third])

        #expect(resolved.map(\.time) == [0, 2])
        #expect(resolved.map(\.entryID) == [second.entryID, third.entryID])
    }
}
