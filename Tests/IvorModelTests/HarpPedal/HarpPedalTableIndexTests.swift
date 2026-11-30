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
        #expect(HarpPedalTable<BeatTime>.Index(0) < HarpPedalTable<BeatTime>.Index(1))
        #expect(!(HarpPedalTable<BeatTime>.Index(1) < HarpPedalTable<BeatTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        let index = HarpPedalTable<BeatTime>.Index(1)
        let same = HarpPedalTable<BeatTime>.Index(1)

        #expect(!(index < same))
    }

    @Test
    func equality() {
        let index = HarpPedalTable<BeatTime>.Index(2)

        #expect(index == HarpPedalTable<BeatTime>.Index(2))
        #expect(index != HarpPedalTable<BeatTime>.Index(3))
    }

    @Test
    func hashable() {
        let indices: Set = [HarpPedalTable<BeatTime>.Index(0),
                            HarpPedalTable<BeatTime>.Index(0),
                            HarpPedalTable<BeatTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func init_storesOffset() {
        #expect(HarpPedalTable<BeatTime>.Index(3).offset == 3)
    }

    @Test
    func tableIndices_runFromStartToEnd() {
        let table = HarpPedalFixture.makeTable()

        #expect(table.startIndex == HarpPedalTable<BeatTime>.Index(0))
        #expect(table.endIndex == HarpPedalTable<BeatTime>.Index(3))
    }
}
