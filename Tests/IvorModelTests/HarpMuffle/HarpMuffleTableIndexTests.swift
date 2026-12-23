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
        #expect(HarpMuffleTable<ScoreTime>.Index(0) < HarpMuffleTable<ScoreTime>.Index(1))
        #expect(!(HarpMuffleTable<ScoreTime>.Index(1) < HarpMuffleTable<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(HarpMuffleTable<ScoreTime>.Index(2) < HarpMuffleTable<ScoreTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(HarpMuffleTable<ScoreTime>.Index(3) == HarpMuffleTable<ScoreTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [HarpMuffleTable<ScoreTime>.Index(0),
                            HarpMuffleTable<ScoreTime>.Index(0),
                            HarpMuffleTable<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(HarpMuffleTable<ScoreTime>.Index(3) != HarpMuffleTable<ScoreTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(HarpMuffleTable<ScoreTime>.Index(5).offset == 5)
    }
}
