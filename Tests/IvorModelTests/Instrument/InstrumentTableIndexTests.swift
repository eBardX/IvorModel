// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing

struct InstrumentTableIndexTests {
}

// MARK: -

extension InstrumentTableIndexTests {
    @Test
    func comparable() {
        #expect(InstrumentTable<ScoreTime>.Index(0) < InstrumentTable<ScoreTime>.Index(1))
        #expect(!(InstrumentTable<ScoreTime>.Index(1) < InstrumentTable<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(InstrumentTable<ScoreTime>.Index(2) < InstrumentTable<ScoreTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(InstrumentTable<ScoreTime>.Index(3) == InstrumentTable<ScoreTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [InstrumentTable<ScoreTime>.Index(0),
                            InstrumentTable<ScoreTime>.Index(0),
                            InstrumentTable<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(InstrumentTable<ScoreTime>.Index(3) != InstrumentTable<ScoreTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(InstrumentTable<ScoreTime>.Index(5).offset == 5)
    }
}
