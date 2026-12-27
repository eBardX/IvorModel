// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct HarpMuffleTableTests {
}

// MARK: -

extension HarpMuffleTableTests {
    private typealias Table = HarpMuffleTable<ScoreTime>

    @Test
    func codable_roundTrip() throws {
        var table = Table()

        table.insert(time: 2, muffle: .all)
        table.insert(time: 0, muffle: .bassWire)
        try table.insert(time: 2, muffle: HarpMuffle(parsing: "D3"))

        let decoded = try codingRoundTrip(table)

        #expect(decoded == table)
        #expect(try encodedJSON(table).contains(#","bass"]"#))
    }

    @Test
    func codable_roundTrip_withExtras() throws {
        var table = Table()

        table.insert(time: 1, muffle: .bassWire, extras: sampleExtras("x"))

        let decoded = try JSONDecoder().decode(Table.self, from: JSONEncoder().encode(table))

        #expect(decoded == table)
        #expect(decoded.hasExtras)
        #expect(decoded.first?.extras == sampleExtras("x"))
    }

    @Test
    func codable_sortsStablyAndFoldsDuplicates() throws {
        let one = try encodedJSON(1 as ScoreTime)
        let two = try encodedJSON(2 as ScoreTime)
        let json = "{\"entries\":[[\(two),\"D3\"],[\(one),\"all\"],[\(two),\"bass\"],[\(two),\"bass\"]]}"
        let table = try decodeJSON(Table.self, json)

        #expect(table.map(\.time) == [1, 2, 2])
        #expect(try table.map(\.muffle) == [.all, HarpMuffle(parsing: "D3"), .bassWire])
    }

    @Test
    func collection_indexOffsetBy() {
        var table = Table()

        table.insert(time: 1, muffle: .all)
        table.insert(time: 2, muffle: .bassWire)

        #expect(table[table.index(table.startIndex, offsetBy: 1)].time == 2)
        #expect(table.index(table.startIndex, offsetBy: 2) == table.endIndex)
    }

    @Test
    func equality_ignoresEntryIDs() {
        var lhs = Table()
        var rhs = Table()

        lhs.insert(time: 1, muffle: .all)
        rhs.insert(time: 1, muffle: .all)

        #expect(lhs == rhs)

        rhs.insert(time: 2, muffle: .all)

        #expect(lhs != rhs)
    }

    @Test
    func hasExtras() {
        var table = Table()

        #expect(!table.hasExtras)

        let entryID = table.insert(time: 1, muffle: .bassWire, extras: sampleExtras("x")).entryID

        #expect(table.hasExtras)

        table.update(entryID: entryID, muffle: .bassWire)

        #expect(!table.hasExtras)

        table.update(entryID: entryID, muffle: .bassWire, extras: sampleExtras("y"))
        table.remove(entryID: entryID)

        #expect(!table.hasExtras)
    }

    @Test
    func insert_differentExtrasDoesNotFold() {
        var table = Table()

        table.insert(time: 1, muffle: .bassWire)

        let result = table.insert(time: 1, muffle: .bassWire, extras: sampleExtras("x"))

        #expect(result.inserted)
        #expect(table.map(\.extras) == [nil, sampleExtras("x")])
    }

    @Test
    func insert_foldsAnIdenticalNeighbor() {
        var table = Table()
        let first = table.insert(time: 1, muffle: .all)
        let second = table.insert(time: 1, muffle: .all)
        let third = table.insert(time: 1, muffle: .bassWire)

        #expect(first.inserted)
        #expect(!second.inserted)
        #expect(second.entryID == first.entryID)
        #expect(third.inserted)
        #expect(table.count == 2)
    }

    @Test
    func insert_keepsTimeOrderAndInsertionOrderAtATime() {
        var table = Table()

        table.insert(time: 3, muffle: .all)
        table.insert(time: 1, muffle: .bassWire)
        table.insert(time: 1, muffle: .all)

        #expect(table.map(\.time) == [1, 1, 3])
        #expect(table.map(\.muffle) == [.bassWire, .all, .all])
    }

    @Test
    func move() {
        var table = Table()
        let moving = table.insert(time: 0, muffle: .all).entryID
        let kept = table.insert(time: 2, muffle: .all).entryID

        let moved = table.move(entryID: moving, to: 3)

        #expect(moved == moving)
        #expect(table.map(\.time) == [2, 3])

        // Landing right after an identical entry folds into it.
        let folded = table.move(entryID: moving, to: 2)
        let missing = table.move(entryID: EntryID(), to: 1)

        #expect(folded == kept)
        #expect(table.count == 1)
        #expect(missing == nil)
    }

    @Test
    func move_keepsExtras() {
        var table = Table()

        let entryID = table.insert(time: 1, muffle: .bassWire, extras: sampleExtras("x")).entryID

        #expect(table.move(entryID: entryID, to: 3) == entryID)
        #expect(table.first?.time == 3)
        #expect(table.first?.extras == sampleExtras("x"))
        #expect(table.hasExtras)
    }

    @Test
    func namedStrings_areThoseOfEveryEntryAtTheTime() throws {
        var table = Table()

        for (time, text) in [(1, "C4 C5"), (1, "bass"), (1, "E4"), (2, "G4")] {
            try table.insert(time: scoreTime(Number(time)), muffle: HarpMuffle(parsing: text))
        }

        #expect(try table.namedStrings(at: scoreTime(1)) == harpStrings("C4 E4 C5"))
        #expect(table.namedStrings(at: scoreTime(3)).isEmpty)
    }

    @Test
    func remove() {
        var table = Table()
        let entryID = table.insert(time: 0, muffle: .all).entryID

        let removedMissing = table.remove(entryID: EntryID())
        let removed = table.remove(entryID: entryID)

        #expect(!removedMissing)
        #expect(removed)
        #expect(table.isEmpty)
    }

    @Test
    func removeAll() {
        var table = Table()

        table.insert(time: 0, muffle: .all)
        table.insert(time: 1, muffle: .bassWire)
        table.removeAll()

        #expect(table.isEmpty)
    }

    @Test
    func removeAll_clearsHasExtras() {
        var table = Table()

        table.insert(time: 1, muffle: .bassWire, extras: sampleExtras("x"))
        table.removeAll()

        #expect(table.isEmpty)
        #expect(!table.hasExtras)
    }

    @Test
    func timeRange() {
        var table = Table()

        #expect(table.timeRange == nil)

        table.insert(time: 3, muffle: .all)
        table.insert(time: 1, muffle: .bassWire)

        #expect(table.timeRange == 1...3)
    }

    @Test
    func update() {
        var table = Table()
        let first = table.insert(time: 1, muffle: .all).entryID
        let second = table.insert(time: 1, muffle: .bassWire).entryID

        let result = table.update(entryID: second, muffle: .all)

        #expect(result.updated)
        #expect(result.removedEntryIDs == [first])
        #expect(table.map(\.entryID) == [second])

        let missing = table.update(entryID: EntryID(), muffle: .all)

        #expect(!missing.updated)
        #expect(missing.removedEntryIDs.isEmpty)
    }

    @Test
    func update_foldsBothNeighbors() {
        var table = Table()
        let first = table.insert(time: 1, muffle: .all).entryID
        let second = table.insert(time: 1, muffle: .bassWire).entryID
        let third = table.insert(time: 1, muffle: .all).entryID

        let result = table.update(entryID: second, muffle: .all)

        #expect(result.updated)
        #expect(Set(result.removedEntryIDs) == [first, third])
        #expect(table.map(\.entryID) == [second])
    }

    @Test
    func update_keepsIdentityAndPlace() throws {
        var table = Table()
        let first = table.insert(time: 1, muffle: .all).entryID
        let second = table.insert(time: 1, muffle: .bassWire).entryID
        let strings = try HarpMuffle(parsing: "D3")

        table.update(entryID: first, muffle: strings)

        #expect(table.map(\.entryID) == [first, second])
        #expect(table.first?.muffle == strings)
    }
}
