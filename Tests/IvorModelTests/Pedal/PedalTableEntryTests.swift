// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct PedalTableEntryTests {
}

// MARK: -

extension PedalTableEntryTests {
    @Test
    func collection_yieldsInsertedEntry() throws {
        var table = PedalTable<ScoreTime>()

        let (entryID, _) = table.insert(time: 2,
                                        level: .down,
                                        extras: makeChannelExtras(3))

        let entry = try #require(table.first)

        #expect(entry.entryID == entryID)
        #expect(entry.extras == makeChannelExtras(3))
        #expect(entry.level == .down)
        #expect(entry.time == 2)
    }

    @Test
    func equality() {
        let stored = PedalTable<ScoreTime>.StoredEntry(time: 1,
                                                       level: .down,
                                                       extras: nil)

        #expect(PedalTable<ScoreTime>.Entry(stored) == PedalTable<ScoreTime>.Entry(stored)) // swiftlint:disable:this identical_operands
    }

    @Test
    func inequality_differentEntryID() {
        let stored1 = PedalTable<ScoreTime>.StoredEntry(time: 1,
                                                        level: .down,
                                                        extras: nil)
        let stored2 = PedalTable<ScoreTime>.StoredEntry(time: 1,
                                                        level: .down,
                                                        extras: nil)

        #expect(PedalTable<ScoreTime>.Entry(stored1) != PedalTable<ScoreTime>.Entry(stored2))
    }

    @Test
    func init_copiesStoredEntry() {
        let entryID = EntryID()
        let stored = PedalTable<ScoreTime>.StoredEntry(entryID: entryID,
                                                       time: 3,
                                                       level: .up,
                                                       extras: makeChannelExtras(1))
        let entry = PedalTable<ScoreTime>.Entry(stored)

        #expect(entry.entryID == entryID)
        #expect(entry.extras == makeChannelExtras(1))
        #expect(entry.level == .up)
        #expect(entry.time == 3)
    }

    @Test
    func init_withoutExtras_hasNilExtras() {
        let stored = PedalTable<ScoreTime>.StoredEntry(time: 0,
                                                       level: .down,
                                                       extras: nil)

        #expect(PedalTable<ScoreTime>.Entry(stored).extras == nil)
    }
}
