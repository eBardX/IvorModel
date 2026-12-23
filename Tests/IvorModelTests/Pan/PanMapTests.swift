// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct PanMapTests {
}

// MARK: -

extension PanMapTests {
    @Test
    func codable_decodeDeduplicatesLegacyDuplicates() throws {
        var map = PanMap<ScoreTime>()

        // Simulates a document saved before `insert`'s dedup rule existed: nothing
        // about `Codable` itself enforces uniqueness, so two exact-duplicate entries
        // can land in `entries` directly, bypassing `insert`'s own guard.
        map.entries = [PanMap<ScoreTime>.StoredEntry(time: 1, pan: .left, extras: nil),
                       PanMap<ScoreTime>.StoredEntry(time: 1, pan: .left, extras: nil)]

        let data = try JSONEncoder().encode(map)
        let decoded = try JSONDecoder().decode(PanMap<ScoreTime>.self, from: data)
        var count = 0

        for _ in decoded {
            count += 1
        }

        #expect(count == 1)
    }

    @Test
    func collection_empty() {
        let map = PanMap<ScoreTime>()

        #expect(map.isEmpty)
        #expect(map.startIndex == map.endIndex)
        #expect(map.first == nil)
        #expect(map.last == nil)
    }

    @Test
    func collection_iteratesEntriesInTimeOrder() {
        var map = PanMap<ScoreTime>()

        let later = map.insert(time: 2,
                               pan: .right)
        let earlier = map.insert(time: 1,
                                 pan: .left)

        #expect(map.count == 2)
        #expect(map.map(\.entryID) == [earlier.entryID, later.entryID])
        #expect(map.map(\.time) == [1, 2])
        #expect(map.first?.pan == .left)
        #expect(map[map.index(after: map.startIndex)].pan == .right)
        #expect(map.index(map.startIndex, offsetBy: 2) == map.endIndex)
        #expect(map.distance(from: map.endIndex, to: map.startIndex) == -2)
        #expect(map.index(before: map.endIndex) == map.index(after: map.startIndex))
    }

    @Test
    func defaultPan() {
        #expect(PanMap<ScoreTime>.defaultPan == .center)
        #expect(PanMap<ScoreTime>()[ScoreTime(3)] == .center)
    }

    @Test
    func forEach_yieldsDistinctIdentities() {
        var map = PanMap<ScoreTime>()
        var ids: [EntryID] = []

        map.insert(time: 1, pan: .left)
        map.insert(time: 2, pan: .right)

        for entry in map {
            ids.append(entry.entryID)
        }

        #expect(Set(ids).count == 2)
    }

    @Test
    func insert_duplicate() {
        var map = PanMap<ScoreTime>()

        let first = map.insert(time: 1, pan: .left)
        let second = map.insert(time: 1, pan: .left)

        #expect(first.inserted)
        #expect(!second.inserted)
        #expect(second.entryID == first.entryID)
    }

    @Test
    func insert_duplicateWithinRunOfSameTime() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: .left)

        let first = map.insert(time: 1, pan: .left)
        let second = map.insert(time: 1, pan: .right)

        map.insert(time: 2, pan: .right)

        let firstAgain = map.insert(time: 1, pan: .left)
        let secondAgain = map.insert(time: 1, pan: .right)

        #expect(!firstAgain.inserted)
        #expect(firstAgain.entryID == first.entryID)
        #expect(!secondAgain.inserted)
        #expect(secondAgain.entryID == second.entryID)
        let other = map.insert(time: 1, pan: .center)

        #expect(other.inserted)
        #expect(map.count == 5)
    }

    @Test
    func insert_new() {
        var map = PanMap<ScoreTime>()

        let first = map.insert(time: 1, pan: .left)
        let second = map.insert(time: 2, pan: .right)

        #expect(first.inserted)
        #expect(second.inserted)
        #expect(second.entryID != first.entryID)
    }

    @Test
    func isEmpty_afterInsert() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1,
                   pan: .right)

        #expect(!map.isEmpty)
    }

    @Test
    func isEmpty_initial() {
        let map = PanMap<ScoreTime>()

        #expect(map.isEmpty)
    }

    @Test
    func last_empty() {
        #expect(PanMap<ScoreTime>().last == nil)
    }

    @Test
    func last_returnsLastEntryInTimeOrder() throws {
        let extras = Extras(elements: [Extra(name: "tag")])
        var map = PanMap<ScoreTime>()

        let later = map.insert(time: 2,
                               pan: .right,
                               extras: extras)

        map.insert(time: 1,
                   pan: .left)

        let last = try #require(map.last)

        #expect(last.entryID == later.entryID)
        #expect(last.time == 2)
        #expect(last.pan == .right)
        #expect(last.extras == extras)
    }

    @Test
    func merge() {
        var map1 = PanMap<ScoreTime>()
        var map2 = PanMap<ScoreTime>()

        map1.insert(time: 1,
                    pan: .left)
        map2.insert(time: 3,
                    pan: .right)
        map1.merge(with: map2)

        #expect(!map1.isEmpty)
    }

    @Test
    func merge_emptyOther_changesNothing() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1, pan: .left)

        let original = map

        map.merge(with: PanMap<ScoreTime>())

        #expect(Array(map) == Array(original))
    }

    @Test
    func merge_intoEmpty_takesTheOthersEntries() {
        var map = PanMap<ScoreTime>()
        var other = PanMap<ScoreTime>()

        other.insert(time: 3, pan: .right)
        map.merge(with: other)

        #expect(Array(map) == Array(other))
    }

    @Test
    func move_found() throws {
        var map = PanMap<ScoreTime>()
        var movedID: EntryID?

        map.insert(time: 1, pan: .left)

        for entry in map {
            movedID = entry.entryID
        }

        let entryID = try #require(movedID, "expected an entry ID")

        let newID = map.move(entryID: entryID, to: 5)

        #expect(newID == entryID)
        #expect(map[ScoreTime(5)] == .left)
    }

    @Test
    func move_notFound() {
        var map = PanMap<ScoreTime>()

        #expect(map.move(entryID: EntryID(), to: 1) == nil)
    }

    @Test
    func remove_entryID_found() throws {
        var map = PanMap<ScoreTime>()
        var removedID: EntryID?

        map.insert(time: 1, pan: .left)

        for entry in map {
            removedID = entry.entryID
        }

        let entryID = try #require(removedID, "expected an entry ID")
        let removed = map.remove(entryID: entryID)

        #expect(removed)
        #expect(map.isEmpty)
    }

    @Test
    func remove_entryID_notFound() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1, pan: .left)

        let removed = map.remove(entryID: EntryID())

        #expect(!removed)
        #expect(!map.isEmpty)
    }

    @Test
    func subscript_atEntryTime_isExact() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1, pan: Pan(horizontal: 30, vertical: 10))
        map.insert(time: 3, pan: .right)

        #expect(map[ScoreTime(1)] == Pan(horizontal: 30, vertical: 10))
    }

    @Test
    func subscript_empty() {
        let map = PanMap<ScoreTime>()

        #expect(map[ScoreTime(1)] == .center)
    }

    @Test
    func subscript_halfTurnRotatesClockwise() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: .center)
        map.insert(time: 2, pan: .behind)

        #expect(abs(map[ScoreTime(1)].horizontal.doubleValue - 90) < 1e-9)
    }

    @Test
    func subscript_integerLiteral_isTime() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0,
                   pan: .left)
        map.insert(time: 1,
                   pan: .right)

        //
        // `1` must resolve to the time subscript, not a position — positions are an opaque
        // `Index` precisely so an integer literal can’t select them:
        //
        let value = map[1]

        #expect(value == .right)
    }

    @Test
    func subscript_interpolatesBothAngles() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: Pan(horizontal: -90, vertical: 0))
        map.insert(time: 2, pan: Pan(horizontal: 90, vertical: 60))

        let pan = map[ScoreTime(1)]

        #expect(abs(pan.horizontal.doubleValue) < 1e-9)
        #expect(abs(pan.vertical.doubleValue - 30) < 1e-9)
    }

    @Test
    func subscript_interpolatesOverhead() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: .center)
        map.insert(time: 2, pan: Pan(horizontal: 0, vertical: 180))

        let pan = map[ScoreTime(1)]

        #expect(abs(pan.horizontal.doubleValue) < 1e-9)
        #expect(abs(pan.vertical.doubleValue - 90) < 1e-9)
    }

    @Test
    func subscript_interpolatesShortestArc() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: Pan(horizontal: 170))
        map.insert(time: 2, pan: Pan(horizontal: -170))

        #expect(abs(map[ScoreTime(1)].horizontal.doubleValue - 180) < 1e-9)
        #expect(abs(map[ScoreTime(Number(numerator: 3, denominator: 2))].horizontal.doubleValue - -175) < 1e-9)
    }

    @Test
    func update_collapsesIntoDuplicate() throws {
        var map = PanMap<ScoreTime>()
        var ids: [EntryID] = []

        map.insert(time: 1, pan: .left)
        map.insert(time: 1, pan: .right)

        for entry in map {
            ids.append(entry.entryID)
        }

        // Editing the second entry back to `.left` makes it an exact duplicate
        // of the first, so it should be dropped rather than left in place.
        let result = try map.update(entryID: #require(ids.last), pan: .left)

        #expect(result.updated)
        #expect(result.removedEntryID == ids.first)

        var remaining: [EntryID] = []

        for entry in map {
            remaining.append(entry.entryID)
        }

        #expect(remaining == [ids.last])
    }

    @Test
    func update_found() throws {
        var map = PanMap<ScoreTime>()
        var foundEntryID: EntryID?

        map.insert(time: 1, pan: .left)

        for entry in map {
            foundEntryID = entry.entryID
        }

        let result = try map.update(entryID: #require(foundEntryID), pan: .right)

        #expect(result.updated)
        #expect(result.removedEntryID == nil)
        #expect(map[ScoreTime(1)] == .right)
    }

    @Test
    func update_notFound() {
        var map = PanMap<ScoreTime>()

        let result = map.update(entryID: EntryID(), pan: .right)

        #expect(!result.updated)
        #expect(result.removedEntryID == nil)
        #expect(map.isEmpty)
    }
}
