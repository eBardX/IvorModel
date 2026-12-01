// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct HarpMuffleTableIndexTests {
}

// MARK: -

extension HarpMuffleTableIndexTests {
    @Test
    func comparable() {
        #expect(HarpMuffleTable<BeatTime>.Index(0) < HarpMuffleTable<BeatTime>.Index(1))
        #expect(!(HarpMuffleTable<BeatTime>.Index(1) < HarpMuffleTable<BeatTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(HarpMuffleTable<BeatTime>.Index(2) < HarpMuffleTable<BeatTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(HarpMuffleTable<BeatTime>.Index(3) == HarpMuffleTable<BeatTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [HarpMuffleTable<BeatTime>.Index(0),
                            HarpMuffleTable<BeatTime>.Index(0),
                            HarpMuffleTable<BeatTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(HarpMuffleTable<BeatTime>.Index(3) != HarpMuffleTable<BeatTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(HarpMuffleTable<BeatTime>.Index(5).offset == 5)
    }
}
