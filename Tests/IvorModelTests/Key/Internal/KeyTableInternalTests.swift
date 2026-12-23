// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct KeyTableInternalTests {
}

// MARK: -

extension KeyTableInternalTests {
    @Test
    func entryIndex_at() throws {
        let table = try makeKeyTable([(0, 0), (1, 2)])

        #expect(table.entryIndex(at: 1) == 1)
        #expect(table.entryIndex(at: scoreTime(frac(1, 2))) == nil)
    }

    @Test
    func firstIndex_entryID() throws {
        let table = try makeKeyTable([(0, 0), (1, 2)])
        let entryID = try #require(table.last).entryID
        let unknownIndex = table.firstIndex(entryID: EntryID())

        #expect(table.firstIndex(entryID: entryID) == 1)
        #expect(unknownIndex == nil)
    }

    @Test
    func governingIndex_at() throws {
        let table = try makeKeyTable([(1, 0), (2, 2)])

        #expect(table.governingIndex(at: 0) == nil)
        #expect(table.governingIndex(at: scoreTime(frac(3, 2))) == 0)
        #expect(table.governingIndex(at: 2) == 1)
        #expect(table.governingIndex(at: 9) == 1)
    }

    @Test
    func hasExtras_in() {
        let plain = KeyTable<ScoreTime>.StoredEntry(time: 0,
                                                    key: key(0),
                                                    extras: nil)
        let extended = KeyTable<ScoreTime>.StoredEntry(time: 1,
                                                       key: key(0),
                                                       extras: sampleExtras("major"))

        #expect(!KeyTable<ScoreTime>.hasExtras(in: []))
        #expect(!KeyTable<ScoreTime>.hasExtras(in: [plain]))
        #expect(KeyTable<ScoreTime>.hasExtras(in: [plain, extended]))
    }

    @Test
    func insertionIndex_for() throws {
        let table = try makeKeyTable([(0, 0), (1, 2)])

        #expect(table.insertionIndex(for: 0) == 1)
        #expect(table.insertionIndex(for: scoreTime(frac(1, 2))) == 1)
        #expect(table.insertionIndex(for: 2) == 2)
    }

    @Test
    func mapTimes_collidingEntriesKeepTheLater() throws {
        let table = try makeKeyTable([(0, 2), (1, -1), (2, 0)])
        let mapped: KeyTable<ScoreTime> = table.mapTimes { $0 == scoreTime(2) ? $0 : scoreTime(0) }

        #expect(mapped.map(\.time) == [scoreTime(0), scoreTime(2)])
        #expect(mapped.map(\.key) == [key(-1), key(0)])
    }

    @Test
    func mapTimes_convertsEveryEntryKeepingIDs() throws {
        let table = try makeKeyTable([(0, 2), (1, -1)])
        let mapped: KeyTable<WallTime> = table.mapTimes { wallTime(UInt(($0.numberValue * 2_000).doubleValue)) }

        #expect(mapped.map(\.time) == [wallTime(0), wallTime(2_000)])
        #expect(mapped.map(\.key) == [key(2), key(-1)])
        #expect(mapped.map(\.entryID) == table.map(\.entryID))
    }
}
