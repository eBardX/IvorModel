// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing

struct PanMapIndexTests {
}

// MARK: -

extension PanMapIndexTests {
    @Test
    func comparable() {
        #expect(PanMap<ScoreTime>.Index(0) < PanMap<ScoreTime>.Index(1))
        #expect(!(PanMap<ScoreTime>.Index(1) < PanMap<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(PanMap<ScoreTime>.Index(2) < PanMap<ScoreTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(PanMap<ScoreTime>.Index(3) == PanMap<ScoreTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [PanMap<ScoreTime>.Index(0),
                            PanMap<ScoreTime>.Index(0),
                            PanMap<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(PanMap<ScoreTime>.Index(3) != PanMap<ScoreTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(PanMap<ScoreTime>.Index(5).offset == 5)
    }
}
