// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing

struct DynamicMapIndexTests {
}

// MARK: -

extension DynamicMapIndexTests {
    @Test
    func comparable() {
        #expect(DynamicMap<ScoreTime>.Index(0) < DynamicMap<ScoreTime>.Index(1))
        #expect(!(DynamicMap<ScoreTime>.Index(1) < DynamicMap<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(DynamicMap<ScoreTime>.Index(2) < DynamicMap<ScoreTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(DynamicMap<ScoreTime>.Index(3) == DynamicMap<ScoreTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [DynamicMap<ScoreTime>.Index(0),
                            DynamicMap<ScoreTime>.Index(0),
                            DynamicMap<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(DynamicMap<ScoreTime>.Index(3) != DynamicMap<ScoreTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(DynamicMap<ScoreTime>.Index(5).offset == 5)
    }
}
