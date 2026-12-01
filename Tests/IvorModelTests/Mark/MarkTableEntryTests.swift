// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct MarkTableEntryTests {
}

// MARK: -

extension MarkTableEntryTests {
    @Test
    func collection_yieldsInsertedEntry() throws {
        var table = MarkTable<BeatTime>()

        let (entryID, _) = table.insert(time: 2,
                                        mark: quarterFermataMark(1))

        let entry = try #require(table.first)

        #expect(entry.entryID == entryID)
        #expect(entry.mark == quarterFermataMark(1))
        #expect(entry.time == 2)
    }

    @Test
    func equality() {
        let stored = MarkTable<BeatTime>.StoredEntry(time: 1,
                                                     mark: .caesura(nil),
                                                     extras: nil)

        #expect(MarkTable<BeatTime>.Entry(stored) == MarkTable<BeatTime>.Entry(stored)) // swiftlint:disable:this identical_operands
    }

    @Test
    func inequality_differentEntryID() {
        let stored1 = MarkTable<BeatTime>.StoredEntry(time: 1,
                                                      mark: .caesura(nil),
                                                      extras: nil)
        let stored2 = MarkTable<BeatTime>.StoredEntry(time: 1,
                                                      mark: .caesura(nil),
                                                      extras: nil)

        #expect(MarkTable<BeatTime>.Entry(stored1) != MarkTable<BeatTime>.Entry(stored2))
    }

    @Test
    func init_copiesStoredEntry() {
        let entryID = EntryID()
        let stored = MarkTable<BeatTime>.StoredEntry(entryID: entryID,
                                                     time: 3,
                                                     mark: quarterFermataMark(2),
                                                     extras: nil)
        let entry = MarkTable<BeatTime>.Entry(stored)

        #expect(entry.entryID == entryID)
        #expect(entry.mark == quarterFermataMark(2))
        #expect(entry.time == 3)
    }
}
