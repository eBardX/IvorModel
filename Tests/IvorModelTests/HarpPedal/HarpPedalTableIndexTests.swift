// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing

struct HarpPedalTableIndexTests {
}

// MARK: -

extension HarpPedalTableIndexTests {
    @Test
    func comparable() {
        #expect(HarpPedalTable<ScoreTime>.Index(0) < HarpPedalTable<ScoreTime>.Index(1))
        #expect(!(HarpPedalTable<ScoreTime>.Index(1) < HarpPedalTable<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        let index = HarpPedalTable<ScoreTime>.Index(1)
        let same = HarpPedalTable<ScoreTime>.Index(1)

        #expect(!(index < same))
    }

    @Test
    func equality() {
        let index = HarpPedalTable<ScoreTime>.Index(2)

        #expect(index == HarpPedalTable<ScoreTime>.Index(2))
        #expect(index != HarpPedalTable<ScoreTime>.Index(3))
    }

    @Test
    func hashable() {
        let indices: Set = [HarpPedalTable<ScoreTime>.Index(0),
                            HarpPedalTable<ScoreTime>.Index(0),
                            HarpPedalTable<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func init_storesOffset() {
        #expect(HarpPedalTable<ScoreTime>.Index(3).offset == 3)
    }

    @Test
    func tableIndices_runFromStartToEnd() {
        let table = HarpPedalFixture.makeTable()

        #expect(table.startIndex == HarpPedalTable<ScoreTime>.Index(0))
        #expect(table.endIndex == HarpPedalTable<ScoreTime>.Index(3))
    }
}
