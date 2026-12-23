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
    private typealias TableSB = HarpPedalTable<ScoreTime>

    @Test
    func mapTimes_collidingKeepsLater() {
        let table = HarpPedalFixture.makeTable()
        let mapped = table.mapTimes { _ in ScoreTime(1) }

        #expect(mapped.map(\.time) == [1])
        #expect(mapped.first?.pedals == HarpPedalFixture.bFlat)
    }

    @Test
    func mapTimes_convertsTimes() {
        let table = HarpPedalFixture.makeTable()
        let wallTimes: [ScoreTime: WallTime] = [0: WallTime(0),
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

    @Test
    func trimmed_beforeAnySetting_isEmpty() {
        var table = TableSB()

        #expect(table.trimmed(to: 1...2).isEmpty)

        table.insert(time: 4, pedals: .allNatural)

        #expect(table.trimmed(to: 1...2).isEmpty)
    }

    @Test
    func trimmed_entersTheSettingInForceAtTheStart() {
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural, extras: HarpPedalFixture.extras)
        table.insert(time: 2, pedals: HarpPedalFixture.fSharp)
        table.insert(time: 4, pedals: HarpPedalFixture.bFlat)

        let trimmed = table.trimmed(to: 1...3)

        #expect(trimmed.map(\.time) == [1, 2])
        #expect(trimmed.map(\.pedals) == [.allNatural, HarpPedalFixture.fSharp])
        #expect(trimmed.first?.extras == HarpPedalFixture.extras)
    }

    @Test
    func trimmed_keepsEntriesAtTheEdges() {
        #expect(HarpPedalFixture.makeTable().trimmed(to: 2...4).map(\.time) == [2, 4])
    }
}
