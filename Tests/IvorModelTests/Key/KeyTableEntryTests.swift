// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct KeyTableEntryTests {
}

// MARK: -

extension KeyTableEntryTests {
    @Test
    func collection_yieldsInsertedEntry() throws {
        var table = KeyTable<ScoreTime>()

        let entryID = try table.insert(time: 2,
                                       key: key(3),
                                       extras: sampleExtras("major"))

        let entry = try #require(table.first)

        #expect(entry.time == 2)
        #expect(entry.entryID == entryID)
        #expect(entry.extras == sampleExtras("major"))
        #expect(entry.key == key(3))
    }

    @Test
    func equality() {
        let stored = KeyTable<ScoreTime>.StoredEntry(time: 1,
                                                     key: key(0),
                                                     extras: nil)

        #expect(KeyTable<ScoreTime>.Entry(stored) == KeyTable<ScoreTime>.Entry(stored)) // swiftlint:disable:this identical_operands
    }

    @Test
    func inequality_differentEntryID() {
        let stored1 = KeyTable<ScoreTime>.StoredEntry(time: 1,
                                                      key: key(0),
                                                      extras: nil)
        let stored2 = KeyTable<ScoreTime>.StoredEntry(time: 1,
                                                      key: key(0),
                                                      extras: nil)

        #expect(KeyTable<ScoreTime>.Entry(stored1) != KeyTable<ScoreTime>.Entry(stored2))
    }

    @Test
    func init_copiesStoredEntry() {
        let entryID = EntryID()
        let stored = KeyTable<ScoreTime>.StoredEntry(entryID: entryID,
                                                     time: 3,
                                                     key: key(-2),
                                                     extras: sampleExtras("dorian"))
        let entry = KeyTable<ScoreTime>.Entry(stored)

        #expect(entry.time == 3)
        #expect(entry.entryID == entryID)
        #expect(entry.extras == sampleExtras("dorian"))
        #expect(entry.key == key(-2))
    }

    @Test
    func init_withoutExtras_hasNilExtras() {
        let stored = KeyTable<ScoreTime>.StoredEntry(time: 0,
                                                     key: key(1),
                                                     extras: nil)

        #expect(KeyTable<ScoreTime>.Entry(stored).extras == nil)
    }
}
