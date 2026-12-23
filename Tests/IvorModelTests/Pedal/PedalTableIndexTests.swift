// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing

struct PedalTableIndexTests {
}

// MARK: -

extension PedalTableIndexTests {
    @Test
    func comparable() {
        #expect(PedalTable<ScoreTime>.Index(0) < PedalTable<ScoreTime>.Index(1))
        #expect(!(PedalTable<ScoreTime>.Index(1) < PedalTable<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(PedalTable<ScoreTime>.Index(2) < PedalTable<ScoreTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(PedalTable<ScoreTime>.Index(3) == PedalTable<ScoreTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [PedalTable<ScoreTime>.Index(0),
                            PedalTable<ScoreTime>.Index(0),
                            PedalTable<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(PedalTable<ScoreTime>.Index(3) != PedalTable<ScoreTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(PedalTable<ScoreTime>.Index(5).offset == 5)
    }
}
