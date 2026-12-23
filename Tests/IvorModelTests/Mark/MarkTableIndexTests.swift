// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct MarkTableIndexTests {
}

// MARK: -

extension MarkTableIndexTests {
    @Test
    func comparable() {
        #expect(MarkTable<ScoreTime>.Index(0) < MarkTable<ScoreTime>.Index(1))
        #expect(!(MarkTable<ScoreTime>.Index(1) < MarkTable<ScoreTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(MarkTable<ScoreTime>.Index(2) < MarkTable<ScoreTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(MarkTable<ScoreTime>.Index(3) == MarkTable<ScoreTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [MarkTable<ScoreTime>.Index(0),
                            MarkTable<ScoreTime>.Index(0),
                            MarkTable<ScoreTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(MarkTable<ScoreTime>.Index(3) != MarkTable<ScoreTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(MarkTable<ScoreTime>.Index(5).offset == 5)
    }
}
