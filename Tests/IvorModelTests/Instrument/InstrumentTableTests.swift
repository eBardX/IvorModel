// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct InstrumentTableTests {
    private let guitar: InstrumentID
    private let piano: InstrumentID

    init() throws {
        self.guitar = instrumentID("Guitar")
        self.piano = instrumentID("Piano")
    }
}

// MARK: -

extension InstrumentTableTests {
    @Test
    func codable_decodeDeduplicatesLegacyDuplicates() throws {
        var table = InstrumentTable<ScoreTime>()

        // Simulates a document saved before `insert`'s dedup rule existed: nothing
        // about `Codable` itself enforces uniqueness, so two exact-duplicate entries
        // can land in `entries` directly, bypassing `insert`'s own guard.
        table.entries = [InstrumentTable<ScoreTime>.StoredEntry(time: 1, instrumentID: guitar, extras: nil),
                         InstrumentTable<ScoreTime>.StoredEntry(time: 1, instrumentID: guitar, extras: nil)]

        let data = try JSONEncoder().encode(table)
        let decoded = try JSONDecoder().decode(InstrumentTable<ScoreTime>.self, from: data)
        var count = 0

        for _ in decoded {
            count += 1
        }

        #expect(count == 1)
    }

    @Test
    func collection_empty() {
        let table = InstrumentTable<ScoreTime>()

        #expect(table.isEmpty)
        #expect(table.startIndex == table.endIndex)
        #expect(table.first == nil)
        #expect(table.last == nil)
    }

    @Test
    func collection_iteratesEntriesInTimeOrder() {
        var table = InstrumentTable<ScoreTime>()

        let later = table.insert(time: 2,
                                 instrumentID: guitar)
        let earlier = table.insert(time: 1,
                                   instrumentID: piano)

        #expect(table.count == 2)
        #expect(table.map(\.entryID) == [earlier.entryID, later.entryID])
        #expect(table.map(\.time) == [1, 2])
        #expect(table.first?.instrumentID == piano)
        #expect(table[table.index(after: table.startIndex)].instrumentID == guitar)
        #expect(table.index(table.startIndex, offsetBy: 2) == table.endIndex)
        #expect(table.distance(from: table.endIndex, to: table.startIndex) == -2)
        #expect(table.index(before: table.endIndex) == table.index(after: table.startIndex))
    }

    @Test
    func forEach() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1,
                     instrumentID: guitar)
        table.insert(time: 3,
                     instrumentID: piano)

        var visited: [(ScoreTime, InstrumentID?)] = []

        for entry in table {
            visited.append((entry.time, entry.instrumentID))
        }

        #expect(visited.count == 2)
        #expect(visited[0].0 == 1 && visited[0].1 == guitar)
        #expect(visited[1].0 == 3 && visited[1].1 == piano)
    }

    @Test
    func forEach_yieldsDistinctIdentities() {
        var table = InstrumentTable<ScoreTime>()
        var ids: [EntryID] = []

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 2, instrumentID: piano)

        for entry in table {
            ids.append(entry.entryID)
        }

        #expect(Set(ids).count == 2)
    }

    @Test
    func hasExtras_initial() {
        let table = InstrumentTable<ScoreTime>()

        #expect(!table.hasExtras)
    }

    @Test
    func hasGap_empty() {
        #expect(InstrumentTable<ScoreTime>().hasGap)
    }

    @Test
    func hasGap_firstEntryAfterZero() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1,
                     instrumentID: guitar)

        #expect(table.hasGap)
    }

    @Test
    func hasGap_firstEntryAtZero() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0,
                     instrumentID: guitar)
        table.insert(time: 2,
                     instrumentID: piano)

        #expect(!table.hasGap)
    }

    @Test
    func hasGap_nilEntry() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0,
                     instrumentID: guitar)
        table.insert(time: 2,
                     instrumentID: nil)

        #expect(table.hasGap)
    }

    @Test
    func insert_duplicate() {
        var table = InstrumentTable<ScoreTime>()

        let first = table.insert(time: 1, instrumentID: guitar)
        let second = table.insert(time: 1, instrumentID: guitar)

        #expect(first.inserted)
        #expect(!second.inserted)
        #expect(second.entryID == first.entryID)
    }

    @Test
    func insert_duplicateWithinRunOfSameTime() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: guitar)

        let first = table.insert(time: 1, instrumentID: guitar)
        let second = table.insert(time: 1, instrumentID: piano)

        table.insert(time: 2, instrumentID: piano)

        let firstAgain = table.insert(time: 1, instrumentID: guitar)
        let secondAgain = table.insert(time: 1, instrumentID: piano)

        #expect(!firstAgain.inserted)
        #expect(firstAgain.entryID == first.entryID)
        #expect(!secondAgain.inserted)
        #expect(secondAgain.entryID == second.entryID)
        #expect(table.count == 4)
    }

    @Test
    func insert_new() {
        var table = InstrumentTable<ScoreTime>()

        let first = table.insert(time: 1, instrumentID: guitar)
        let second = table.insert(time: 2, instrumentID: piano)

        #expect(first.inserted)
        #expect(second.inserted)
        #expect(second.entryID != first.entryID)
    }

    @Test
    func insert_nilEntry_duplicateCollapses() {
        var table = InstrumentTable<ScoreTime>()

        let first = table.insert(time: 2,
                                 instrumentID: nil)
        let second = table.insert(time: 2,
                                  instrumentID: nil)

        #expect(second.entryID == first.entryID)
        #expect(!second.inserted)
        #expect(table.count == 1)
    }

    @Test
    func insert_nilEntry_isAStep() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0,
                     instrumentID: guitar)
        table.insert(time: 2,
                     instrumentID: nil)
        table.insert(time: 4,
                     instrumentID: piano)

        #expect(table[ScoreTime(1)] == guitar)
        #expect(table[ScoreTime(3)] == nil)
        #expect(table[ScoreTime(5)] == piano)
    }

    @Test
    func instrumentIDs_eachOnceInOrderOfFirstUse() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 4,
                     instrumentID: guitar)
        table.insert(time: 1,
                     instrumentID: piano)
        table.insert(time: 8,
                     instrumentID: piano)
        table.insert(time: 12,
                     instrumentID: guitar)

        //
        // The gap before the first entry, at 1, refers to no instrument, so it isn't listed:
        //
        #expect(table.instrumentIDs == [piano, guitar])
    }

    @Test
    func instrumentIDs_empty() {
        #expect(InstrumentTable<ScoreTime>().instrumentIDs.isEmpty)
    }

    @Test
    func instrumentIDs_firstEntryAtZero() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0,
                     instrumentID: piano)
        table.insert(time: 4,
                     instrumentID: guitar)

        #expect(table.instrumentIDs == [piano, guitar])
    }

    @Test
    func instrumentIDs_skipsNilEntries() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0,
                     instrumentID: nil)
        table.insert(time: 4,
                     instrumentID: guitar)
        table.insert(time: 6,
                     instrumentID: nil)

        #expect(table.instrumentIDs == [guitar])
    }

    @Test
    func isEmpty_afterInsert() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1,
                     instrumentID: guitar)

        #expect(!table.isEmpty)
    }

    @Test
    func isEmpty_initial() {
        let table = InstrumentTable<ScoreTime>()

        #expect(table.isEmpty)
    }

    @Test
    func last_empty() {
        #expect(InstrumentTable<ScoreTime>().last == nil)
    }

    @Test
    func last_returnsLastEntryInTimeOrder() throws {
        let extras = Extras(elements: [Extra(name: "tag")])
        var table = InstrumentTable<ScoreTime>()

        let later = table.insert(time: 2,
                                 instrumentID: guitar,
                                 extras: extras)

        table.insert(time: 1,
                     instrumentID: piano)

        let last = try #require(table.last)

        #expect(last.entryID == later.entryID)
        #expect(last.time == 2)
        #expect(last.instrumentID == guitar)
        #expect(last.extras == extras)
    }

    @Test
    func merge() {
        var map1 = InstrumentTable<ScoreTime>()
        var map2 = InstrumentTable<ScoreTime>()

        map1.insert(time: 1,
                    instrumentID: guitar)
        map2.insert(time: 3,
                    instrumentID: piano)
        map1.merge(with: map2)

        #expect(map1[1] == guitar)
        #expect(map1[3] == piano)
    }

    @Test
    func merge_emptyOther_changesNothing() {
        var map = InstrumentTable<ScoreTime>()

        map.insert(time: 1, instrumentID: guitar)

        let original = map

        map.merge(with: InstrumentTable<ScoreTime>())

        #expect(Array(map) == Array(original))
    }

    @Test
    func merge_intoEmpty_takesTheOthersEntries() {
        var map = InstrumentTable<ScoreTime>()
        var other = InstrumentTable<ScoreTime>()

        other.insert(time: 3, instrumentID: piano)
        map.merge(with: other)

        #expect(Array(map) == Array(other))
    }

    @Test
    func move_found() throws {
        var table = InstrumentTable<ScoreTime>()
        var movedID: EntryID?

        table.insert(time: 1, instrumentID: guitar)

        for entry in table {
            movedID = entry.entryID
        }

        let entryID = try #require(movedID)
        let newID = table.move(entryID: entryID, to: 5)

        #expect(newID == entryID)
        #expect(table[ScoreTime(5)] == guitar)
    }

    @Test
    func move_notFound() {
        var table = InstrumentTable<ScoreTime>()

        #expect(table.move(entryID: EntryID(), to: 1) == nil)
    }

    @Test
    func remove_entryID_found() throws {
        var table = InstrumentTable<ScoreTime>()
        var removedID: EntryID?

        table.insert(time: 1, instrumentID: guitar)

        for entry in table {
            removedID = entry.entryID
        }

        let entryID = try #require(removedID)
        let removed = table.remove(entryID: entryID)

        #expect(removed)
        #expect(table.isEmpty)
    }

    @Test
    func remove_entryID_notFound() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1, instrumentID: guitar)

        let removed = table.remove(entryID: EntryID())

        #expect(!removed)
        #expect(!table.isEmpty)
    }

    @Test
    func subscript_afterInsert() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 2,
                     instrumentID: guitar)
        table.insert(time: 5,
                     instrumentID: piano)

        #expect(table[ScoreTime(1)] == nil)
        #expect(table[ScoreTime(2)] == guitar)
        #expect(table[ScoreTime(3)] == guitar)
        #expect(table[ScoreTime(5)] == piano)
        #expect(table[ScoreTime(7)] == piano)
    }

    @Test
    func subscript_beforeFirstEntry_isNil() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 2,
                     instrumentID: guitar)

        #expect(table[ScoreTime(0)] == nil)
        #expect(table[ScoreTime(1)] == nil)
        #expect(table[ScoreTime(2)] == guitar)
    }

    @Test
    func subscript_empty() {
        let table = InstrumentTable<ScoreTime>()

        #expect(table[ScoreTime(1)] == nil)
    }

    @Test
    func subscript_integerLiteral_isTime() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0,
                     instrumentID: piano)
        table.insert(time: 1,
                     instrumentID: guitar)

        //
        // `1` must resolve to the time subscript, not a position — positions are an opaque
        // `Index` precisely so an integer literal can’t select them:
        //
        let value = table[1]

        #expect(value == guitar)
    }

    @Test
    func update_collapsesIntoDuplicate() throws {
        var table = InstrumentTable<ScoreTime>()
        var ids: [EntryID] = []

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 1, instrumentID: piano)

        for entry in table {
            ids.append(entry.entryID)
        }

        // Editing the second entry back to `guitar` makes it an exact duplicate
        // of the first, so it should be dropped rather than left in place.
        let result = try table.update(entryID: #require(ids.last), instrumentID: guitar)

        #expect(result.updated)
        #expect(result.removedEntryID == ids.first)

        var remaining: [EntryID] = []

        for entry in table {
            remaining.append(entry.entryID)
        }

        #expect(remaining == [ids.last])
    }

    @Test
    func update_found() throws {
        var table = InstrumentTable<ScoreTime>()
        var foundEntryID: EntryID?

        table.insert(time: 1, instrumentID: guitar)

        for entry in table {
            foundEntryID = entry.entryID
        }

        let result = try table.update(entryID: #require(foundEntryID), instrumentID: piano)

        #expect(result.updated)
        #expect(result.removedEntryID == nil)
        #expect(table[ScoreTime(1)] == piano)
    }

    @Test
    func update_notFound() {
        var table = InstrumentTable<ScoreTime>()

        let result = table.update(entryID: EntryID(), instrumentID: piano)

        #expect(!result.updated)
        #expect(result.removedEntryID == nil)
        #expect(table.isEmpty)
    }
}
