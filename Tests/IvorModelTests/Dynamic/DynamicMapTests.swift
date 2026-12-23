// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct DynamicMapTests {
}

// MARK: -

extension DynamicMapTests {
    @Test
    func codable_decodeDeduplicatesLegacyDuplicates() throws {
        var map = DynamicMap<ScoreTime>()

        // Simulates a document saved before `insert`'s dedup rule existed: nothing
        // about `Codable` itself enforces uniqueness, so two exact-duplicate entries
        // can land in `entries` directly, bypassing `insert`'s own guard.
        map.entries = [DynamicMap<ScoreTime>.StoredEntry(time: 1, dynamic: .f, extras: nil),
                       DynamicMap<ScoreTime>.StoredEntry(time: 1, dynamic: .f, extras: nil)]

        let data = try JSONEncoder().encode(map)
        let decoded = try JSONDecoder().decode(DynamicMap<ScoreTime>.self, from: data)
        var count = 0

        for _ in decoded {
            count += 1
        }

        #expect(count == 1)
    }

    @Test
    func collection_empty() {
        let map = DynamicMap<ScoreTime>()

        #expect(map.isEmpty)
        #expect(map.startIndex == map.endIndex)
        #expect(map.first == nil)
        #expect(map.last == nil)
    }

    @Test
    func collection_iteratesEntriesInTimeOrder() {
        var map = DynamicMap<ScoreTime>()

        let later = map.insert(time: 2,
                               dynamic: .ff)
        let earlier = map.insert(time: 1,
                                 dynamic: .p)

        #expect(map.count == 2)
        #expect(map.map(\.entryID) == [earlier.entryID, later.entryID])
        #expect(map.map(\.time) == [1, 2])
        #expect(map.first?.dynamic == .p)
        #expect(map[map.index(after: map.startIndex)].dynamic == .ff)
        #expect(map.index(map.startIndex, offsetBy: 2) == map.endIndex)
        #expect(map.distance(from: map.endIndex, to: map.startIndex) == -2)
        #expect(map.index(before: map.endIndex) == map.index(after: map.startIndex))
    }

    @Test
    func defaultDynamic() {
        #expect(DynamicMap<ScoreTime>.defaultDynamic == .mp)
        #expect(DynamicMap<ScoreTime>()[ScoreTime(3)] == .mp)
    }

    @Test
    func forEach() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1,
                   dynamic: .f)
        map.insert(time: 3,
                   dynamic: .p)

        var keys: [ScoreTime] = []

        for entry in map {
            keys.append(entry.time)
        }

        #expect(keys.count == 2)
        #expect(keys[0] == 1)
        #expect(keys[1] == 3)
    }

    @Test
    func forEach_yieldsDistinctIdentities() {
        var map = DynamicMap<ScoreTime>()
        var ids: [EntryID] = []

        map.insert(time: 1, dynamic: .f)
        map.insert(time: 2, dynamic: .p)

        for entry in map {
            ids.append(entry.entryID)
        }

        #expect(Set(ids).count == 2)
    }

    @Test
    func insert_duplicate() {
        var map = DynamicMap<ScoreTime>()

        let first = map.insert(time: 1, dynamic: .f)
        let second = map.insert(time: 1, dynamic: .f)

        #expect(first.inserted)
        #expect(!second.inserted)
        #expect(second.entryID == first.entryID)
    }

    @Test
    func insert_duplicateWithinRunOfSameTime() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .p)

        let first = map.insert(time: 1, dynamic: .p)
        let second = map.insert(time: 1, dynamic: .f)

        map.insert(time: 2, dynamic: .f)

        let firstAgain = map.insert(time: 1, dynamic: .p)
        let secondAgain = map.insert(time: 1, dynamic: .f)

        #expect(!firstAgain.inserted)
        #expect(firstAgain.entryID == first.entryID)
        #expect(!secondAgain.inserted)
        #expect(secondAgain.entryID == second.entryID)
        let other = map.insert(time: 1, dynamic: .mf)

        #expect(other.inserted)
        #expect(map.count == 5)
    }

    @Test
    func insert_new() {
        var map = DynamicMap<ScoreTime>()

        let first = map.insert(time: 1, dynamic: .f)
        let second = map.insert(time: 2, dynamic: .p)

        #expect(first.inserted)
        #expect(second.inserted)
        #expect(second.entryID != first.entryID)
    }

    @Test
    func isEmpty_afterInsert() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1,
                   dynamic: .mf)

        #expect(!map.isEmpty)
    }

    @Test
    func isEmpty_initial() {
        let map = DynamicMap<ScoreTime>()

        #expect(map.isEmpty)
    }

    @Test
    func last_empty() {
        #expect(DynamicMap<ScoreTime>().last == nil)
    }

    @Test
    func last_returnsLastEntryInTimeOrder() throws {
        let extras = Extras(elements: [Extra(name: "tag")])
        var map = DynamicMap<ScoreTime>()

        let later = map.insert(time: 2,
                               dynamic: .ff,
                               extras: extras)

        map.insert(time: 1,
                   dynamic: .mf)

        let last = try #require(map.last)

        #expect(last.entryID == later.entryID)
        #expect(last.time == 2)
        #expect(last.dynamic == .ff)
        #expect(last.extras == extras)
    }

    @Test
    func merge() {
        var map1 = DynamicMap<ScoreTime>()
        var map2 = DynamicMap<ScoreTime>()

        map1.insert(time: 1,
                    dynamic: .f)
        map2.insert(time: 3,
                    dynamic: .p)
        map1.merge(with: map2)

        #expect(!map1.isEmpty)
    }

    @Test
    func merge_emptyOther_changesNothing() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1, dynamic: .f)

        let original = map

        map.merge(with: DynamicMap<ScoreTime>())

        #expect(Array(map) == Array(original))
    }

    @Test
    func merge_intoEmpty_takesTheOthersEntries() {
        var map = DynamicMap<ScoreTime>()
        var other = DynamicMap<ScoreTime>()

        other.insert(time: 3, dynamic: .p)
        map.merge(with: other)

        #expect(Array(map) == Array(other))
    }

    @Test
    func move_found() throws {
        var map = DynamicMap<ScoreTime>()
        var movedID: EntryID?

        map.insert(time: 1, dynamic: .f)

        for entry in map {
            movedID = entry.entryID
        }

        let entryID = try #require(movedID)
        let newID = map.move(entryID: entryID, to: 5)

        #expect(newID == entryID)
        #expect(map[ScoreTime(5)] == .f)
    }

    @Test
    func move_notFound() {
        var map = DynamicMap<ScoreTime>()

        #expect(map.move(entryID: EntryID(), to: 1) == nil)
    }

    @Test
    func remove_entryID_found() throws {
        var map = DynamicMap<ScoreTime>()
        var removedID: EntryID?

        map.insert(time: 1, dynamic: .f)

        for entry in map {
            removedID = entry.entryID
        }

        let entryID = try #require(removedID)
        let removed = map.remove(entryID: entryID)

        #expect(removed)
        #expect(map.isEmpty)
    }

    @Test
    func remove_entryID_notFound() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1, dynamic: .f)

        let removed = map.remove(entryID: EntryID())

        #expect(!removed)
        #expect(!map.isEmpty)
    }

    @Test
    func subscript_atEntries_isExact() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .pp)
        map.insert(time: 3, dynamic: .ff)
        map.insert(time: 7, dynamic: .p)

        #expect(map[0 as ScoreTime] == .pp)
        #expect(map[3 as ScoreTime] == .ff)
        #expect(map[7 as ScoreTime] == .p)
    }

    @Test
    func subscript_empty() {
        let map = DynamicMap<ScoreTime>()

        #expect(map[ScoreTime(1)] == .mp)
    }

    @Test
    func subscript_equalLevels_isExactThroughout() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .f)
        map.insert(time: 3, dynamic: .f)

        #expect(map[1 as ScoreTime] == .f)
        #expect(map[2 as ScoreTime] == .f)
    }

    @Test
    func subscript_fadeFromSilence_startsAtTheFloor() throws {
        let silence = try #require(Dynamic(numberValue: 0))
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: silence)
        map.insert(time: 4, dynamic: .ff)

        #expect(map[0 as ScoreTime] == silence)
        #expect(isClose(map[ScoreTime(Number(0.000001))], 0.05))
        #expect(isClose(map[2 as ScoreTime], (0.05 * 0.8).squareRoot()))
        #expect(map[4 as ScoreTime] == .ff)
    }

    @Test
    func subscript_fadeToAndFromALevelBelowTheFloor_staysAtThatLevel() throws {
        let silence = try #require(Dynamic(numberValue: 0))
        let faint = try #require(Dynamic(numberValue: Number(numerator: 1, denominator: 50)))
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: silence)
        map.insert(time: 4, dynamic: faint)
        map.insert(time: 8, dynamic: silence)

        #expect(isClose(map[1 as ScoreTime], 0.02))
        #expect(isClose(map[7 as ScoreTime], 0.02))
        #expect(map[8 as ScoreTime] == silence)
    }

    @Test
    func subscript_fadeToSilence_endsAtTheFloor() throws {
        let silence = try #require(Dynamic(numberValue: 0))
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .ff)
        map.insert(time: 4, dynamic: silence)

        #expect(map[0 as ScoreTime] == .ff)
        #expect(isClose(map[2 as ScoreTime], 0.8 * pow(0.05 / 0.8, 0.25)))
        #expect(isClose(map[ScoreTime(Number(3.999999))], 0.05))
        #expect(map[4 as ScoreTime] == silence)
    }

    @Test
    func subscript_fallingRamp_fallsFastestAtTheEnd() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .f)
        map.insert(time: 4, dynamic: .p)

        let levels = (0...4).map { map[ScoreTime(Number($0))].doubleValue }
        let ratios = zip(levels, levels.dropFirst()).map { $1 / $0 }

        #expect(isClose(map[2 as ScoreTime], 0.7 * pow(0.4 / 0.7, 0.25)))
        #expect(zip(ratios, ratios.dropFirst()).allSatisfy { $1 < $0 })
    }

    @Test
    func subscript_integerLiteral_isTime() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0,
                   dynamic: .p)
        map.insert(time: 1,
                   dynamic: .ff)

        //
        // `1` must resolve to the time subscript, not a position — positions are an opaque
        // `Index` precisely so an integer literal can’t select them:
        //
        let value = map[1]

        #expect(value == .ff)
    }

    @Test(arguments: [(Dynamic.pppp, Dynamic.ffff), (.ffff, .pppp), (.mf, .f), (.ff, .pp)])
    func subscript_ramp_staysBetweenItsEnds(start: Dynamic,
                                            end: Dynamic) {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: start)
        map.insert(time: 1, dynamic: end)

        let range = min(start, end)...max(start, end)

        #expect((0...300).allSatisfy { range.contains(map[ScoreTime(Number(numerator: $0, denominator: 300))]) })
    }

    @Test
    func subscript_risingRamp_changesByEqualRatios() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .p)
        map.insert(time: 4, dynamic: .f)

        let levels = (0...4).map { map[ScoreTime(Number($0))].doubleValue }
        let ratio = pow(0.7 / 0.4, 0.25)

        #expect(isClose(map[2 as ScoreTime], (0.4 * 0.7).squareRoot()))
        #expect(zip(levels, levels.dropFirst()).allSatisfy { abs($1 / $0 - ratio) < 1e-9 })
    }

    @Test
    func update_collapsesIntoDuplicate() throws {
        var map = DynamicMap<ScoreTime>()
        var ids: [EntryID] = []

        map.insert(time: 1, dynamic: .f)
        map.insert(time: 1, dynamic: .p)

        for entry in map {
            ids.append(entry.entryID)
        }

        // Editing the second entry back to `.f` makes it an exact duplicate of
        // the first, so it should be dropped rather than left in place.
        let result = try map.update(entryID: #require(ids.last), dynamic: .f)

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
        var map = DynamicMap<ScoreTime>()
        var foundEntryID: EntryID?

        map.insert(time: 1, dynamic: .f)

        for entry in map {
            foundEntryID = entry.entryID
        }

        let result = try map.update(entryID: #require(foundEntryID), dynamic: .p)

        #expect(result.updated)
        #expect(result.removedEntryID == nil)
        #expect(map[ScoreTime(1)] == .p)
    }

    @Test
    func update_notFound() {
        var map = DynamicMap<ScoreTime>()

        let result = map.update(entryID: EntryID(), dynamic: .p)

        #expect(!result.updated)
        #expect(result.removedEntryID == nil)
        #expect(map.isEmpty)
    }
}
