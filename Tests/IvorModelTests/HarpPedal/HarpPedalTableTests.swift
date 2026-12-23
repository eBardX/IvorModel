// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct HarpPedalTableTests {
}

// MARK: -

extension HarpPedalTableTests {
    private typealias TableSB = HarpPedalTable<ScoreTime>

    @Test
    func changes_firstEntryIsNil() throws {
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural)

        let first = try #require(table.indices.first)

        #expect(table.changes(at: first) == nil)
    }

    @Test
    func changes_laterEntries() {
        let table = HarpPedalFixture.makeTable()
        let changes = table.indices.map { table.changes(at: $0) }

        #expect(changes == [nil,
                            HarpPedals.Changes([.f: .sharp]),
                            HarpPedals.Changes([.b: .flat, .f: .natural])])
    }

    @Test
    func codable_golden() throws {
        let encoder = JSONEncoder()

        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

        let data = try encoder.encode(HarpPedalFixture.makeTable())

        #expect(String(bytes: data, encoding: .utf8)
                == #"{"entries":[["0","---|----"],["2","---|-v--"],["4","--^|----"]]}"#)
    }

    @Test
    func codable_rejectsSharedTime() {
        let data = Data(#"{"entries":[["0","---|----"],["0","---|-v--"]]}"#.utf8)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(TableSB.self, from: data)
        }
    }

    @Test
    func codable_rejectsUnorderedEntries() {
        let data = Data(#"{"entries":[["2","---|----"],["0","---|-v--"]]}"#.utf8)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(TableSB.self, from: data)
        }
    }

    @Test
    func codable_roundTrip() throws {
        let table = HarpPedalFixture.makeTable()
        let data = try JSONEncoder().encode(table)

        #expect(try JSONDecoder().decode(TableSB.self, from: data) == table)
    }

    @Test
    func codable_roundTrip_withExtras() throws {
        var table = TableSB()

        table.insert(time: 1, pedals: HarpPedalFixture.fSharp, extras: HarpPedalFixture.extras)

        let decoded = try JSONDecoder().decode(TableSB.self, from: JSONEncoder().encode(table))

        #expect(decoded == table)
        #expect(decoded.hasExtras)
        #expect(decoded.first?.extras == HarpPedalFixture.extras)
    }

    @Test
    func equatable_ignoresIdentity() {
        let table1 = HarpPedalFixture.makeTable()
        let table2 = HarpPedalFixture.makeTable()

        #expect(table1.map(\.entryID) != table2.map(\.entryID))
        #expect(table1 == table2)
    }

    @Test
    func hasExtras() {
        var table = TableSB()

        #expect(!table.hasExtras)

        let entryID = table.insert(time: 1, pedals: HarpPedalFixture.fSharp, extras: HarpPedalFixture.extras).entryID

        #expect(table.hasExtras)

        table.update(entryID: entryID, pedals: HarpPedalFixture.fSharp)

        #expect(!table.hasExtras)
    }

    @Test
    func insert_doesNotFoldIntoFollowing() {
        var table = TableSB()

        table.insert(time: 4, pedals: HarpPedalFixture.fSharp)

        let result = table.insert(time: 0, pedals: HarpPedalFixture.fSharp)

        #expect(result.inserted)
        #expect(table.map(\.time) == [0, 4])
    }

    @Test
    func insert_doesNotFoldWithExtras() {
        var table = TableSB()

        table.insert(time: 0, pedals: HarpPedalFixture.fSharp)

        let result = table.insert(time: 4, pedals: HarpPedalFixture.fSharp, extras: HarpPedalFixture.extras)

        #expect(result.inserted)
        #expect(table.count == 2)
    }

    @Test
    func insert_foldsIntoIdenticalPrevious() {
        var table = TableSB()

        let firstID = table.insert(time: 0, pedals: HarpPedalFixture.fSharp).entryID
        let result = table.insert(time: 4, pedals: HarpPedalFixture.fSharp)

        #expect(result.entryID == firstID)
        #expect(!result.inserted)
        #expect(table.count == 1)
    }

    @Test
    func insert_keepsTimeOrder() {
        var table = TableSB()

        table.insert(time: 4, pedals: HarpPedalFixture.bFlat)
        table.insert(time: 0, pedals: .allNatural)
        table.insert(time: 2, pedals: HarpPedalFixture.fSharp)

        #expect(table.map(\.time) == [0, 2, 4])
        #expect(table.map(\.pedals) == [.allNatural, HarpPedalFixture.fSharp, HarpPedalFixture.bFlat])
    }

    @Test
    func insert_occupiedTimeReplacesSetting() {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.index(after: table.startIndex)].entryID
        let result = table.insert(time: 2, pedals: HarpPedalFixture.bFlat, extras: HarpPedalFixture.extras)

        #expect(result.entryID == entryID)
        #expect(!result.inserted)
        #expect(table.map(\.time) == [0, 2, 4])
        #expect(table[ScoreTime(2)] == HarpPedalFixture.bFlat)
        #expect(table.hasExtras)
    }

    @Test
    func move_entryToFreeTime() throws {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.index(after: table.startIndex)].entryID

        let moved = try table.move(entryID: entryID, to: 6)

        #expect(moved)
        #expect(table.map(\.time) == [0, 4, 6])
        #expect(table.last?.entryID == entryID)
        #expect(table.last?.pedals == HarpPedalFixture.fSharp)
    }

    @Test
    func move_toOccupiedTimeThrows() {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.startIndex].entryID

        #expect(throws: TableSB.Error.entryExists(4)) {
            try table.move(entryID: entryID, to: 4)
        }

        #expect(table == HarpPedalFixture.makeTable())
    }

    @Test
    func move_toOwnTime() throws {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.startIndex].entryID

        let moved = try table.move(entryID: entryID, to: 0)

        #expect(moved)
        #expect(table == HarpPedalFixture.makeTable())
    }

    @Test
    func move_unknownEntryID() throws {
        var table = HarpPedalFixture.makeTable()

        let moved = try table.move(entryID: EntryID(), to: 8)

        #expect(!moved)
    }

    @Test
    func remove() {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.index(after: table.startIndex)].entryID

        let removed = table.remove(entryID: entryID)
        let removedAgain = table.remove(entryID: entryID)

        #expect(removed)
        #expect(!removedAgain)
        #expect(table.map(\.time) == [0, 4])
    }

    @Test
    func removeAll() {
        var table = HarpPedalFixture.makeTable()

        table.insert(time: 8, pedals: HarpPedalFixture.fSharp, extras: HarpPedalFixture.extras)
        table.removeAll()

        #expect(table.isEmpty)
        #expect(!table.hasExtras)
        #expect(table[ScoreTime(8)] == nil)
    }

    @Test
    func subscript_time() {
        let table = HarpPedalFixture.makeTable()

        #expect(table[ScoreTime(0)] == .allNatural)
        #expect(table[ScoreTime(1)] == .allNatural)
        #expect(table[ScoreTime(2)] == HarpPedalFixture.fSharp)
        #expect(table[ScoreTime(3.5)] == HarpPedalFixture.fSharp)
        #expect(table[ScoreTime(4)] == HarpPedalFixture.bFlat)
        #expect(table[ScoreTime(100)] == HarpPedalFixture.bFlat)
    }

    @Test
    func subscript_time_beforeFirstEntry() {
        var table = TableSB()

        #expect(table[ScoreTime(0)] == nil)

        table.insert(time: 2, pedals: .allNatural)

        #expect(table[ScoreTime(1)] == nil)
        #expect(table[ScoreTime(2)] == .allNatural)
    }

    @Test
    func timeRange() {
        #expect(TableSB().timeRange == nil)
        #expect(HarpPedalFixture.makeTable().timeRange == ScoreTime(0)...4)
    }

    @Test
    func update() {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.index(after: table.startIndex)].entryID

        let updated = table.update(entryID: entryID, pedals: HarpPedalFixture.bFlat)
        let updatedUnknown = table.update(entryID: EntryID(), pedals: HarpPedalFixture.bFlat)

        #expect(updated)
        #expect(!updatedUnknown)
        #expect(table.map(\.time) == [0, 2, 4])
        #expect(table[ScoreTime(2)] == HarpPedalFixture.bFlat)
        #expect(table[ScoreTime(4)] == HarpPedalFixture.bFlat)
    }

    @Test
    func update_doesNotFold() {
        var table = HarpPedalFixture.makeTable()

        let entryID = table[table.index(after: table.startIndex)].entryID

        table.update(entryID: entryID, pedals: .allNatural)

        #expect(table.count == 3)
    }
}
