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
        #expect(MarkTable<BeatTime>.Index(0) < MarkTable<BeatTime>.Index(1))
        #expect(!(MarkTable<BeatTime>.Index(1) < MarkTable<BeatTime>.Index(0)))
    }

    @Test
    func comparable_notLessThanSelf() {
        #expect(!(MarkTable<BeatTime>.Index(2) < MarkTable<BeatTime>.Index(2))) // swiftlint:disable:this identical_operands
    }

    @Test
    func equality() {
        #expect(MarkTable<BeatTime>.Index(3) == MarkTable<BeatTime>.Index(3)) // swiftlint:disable:this identical_operands
    }

    @Test
    func hashable() {
        let indices: Set = [MarkTable<BeatTime>.Index(0),
                            MarkTable<BeatTime>.Index(0),
                            MarkTable<BeatTime>.Index(1)]

        #expect(indices.count == 2)
    }

    @Test
    func inequality() {
        #expect(MarkTable<BeatTime>.Index(3) != MarkTable<BeatTime>.Index(4))
    }

    @Test
    func init_storesOffset() {
        #expect(MarkTable<BeatTime>.Index(5).offset == 5)
    }
}
