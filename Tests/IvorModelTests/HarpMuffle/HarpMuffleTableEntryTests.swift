// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct HarpMuffleTableEntryTests {
}

// MARK: -

extension HarpMuffleTableEntryTests {
    @Test
    func equality_includesTheEntryID() {
        let stored1 = HarpMuffleTable<BeatTime>.StoredEntry(time: 1, muffle: .all, extras: nil)
        let stored2 = HarpMuffleTable<BeatTime>.StoredEntry(time: 1, muffle: .all, extras: nil)

        #expect(HarpMuffleTable<BeatTime>.Entry(stored1) == HarpMuffleTable<BeatTime>.Entry(stored1)) // swiftlint:disable:this identical_operands
        #expect(HarpMuffleTable<BeatTime>.Entry(stored1) != HarpMuffleTable<BeatTime>.Entry(stored2))
    }

    @Test
    func init_fromTable() throws {
        var table = HarpMuffleTable<BeatTime>()

        let (entryID, _) = table.insert(time: 2, muffle: .bassWire)

        let entry = try #require(table.first)

        #expect(entry.entryID == entryID)
        #expect(entry.muffle == .bassWire)
        #expect(entry.time == 2)
    }
}
