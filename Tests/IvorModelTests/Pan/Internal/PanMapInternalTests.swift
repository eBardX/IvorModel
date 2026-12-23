// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct PanMapInternalTests {
}

// MARK: -

extension PanMapInternalTests {
    @Test
    func deduplicated_empty() {
        #expect(PanMap<ScoreTime>.deduplicated([]).isEmpty)
    }

    @Test
    func deduplicated_keepsFirstOccurrence() {
        let first = PanMap<ScoreTime>.StoredEntry(time: 1, pan: .left, extras: nil)
        let duplicate = PanMap<ScoreTime>.StoredEntry(time: 1, pan: .left, extras: nil)
        let distinct = PanMap<ScoreTime>.StoredEntry(time: 2, pan: .right, extras: nil)
        let result = PanMap<ScoreTime>.deduplicated([first, duplicate, distinct])

        #expect(result.count == 2)
        #expect(result[0].entryID == first.entryID)
        #expect(result[1].entryID == distinct.entryID)
    }

    @Test
    func firstIndex_entryID_found() throws {
        var map = PanMap<ScoreTime>()
        var foundEntryID: EntryID?

        map.insert(time: 1, pan: .left)

        for entry in map {
            foundEntryID = entry.entryID
        }

        #expect(try map.firstIndex(entryID: #require(foundEntryID)) == 0)
    }

    @Test
    func firstIndex_entryID_notFound() {
        let map = PanMap<ScoreTime>()
        let position = map.firstIndex(entryID: EntryID())

        #expect(position == nil)
    }

    @Test
    func firstIndex_found() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1, pan: .left)
        map.insert(time: 2, pan: .right)

        #expect(map.firstIndex(time: 2, pan: .right, extras: nil) == 1)
    }

    @Test
    func firstIndex_notFound() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1, pan: .left)

        let index = map.firstIndex(time: 2, pan: .right, extras: nil)

        #expect(index == nil)
    }

    @Test
    func hasExtras_withExtras() {
        let entries = [PanMap<ScoreTime>.StoredEntry(time: 1,
                                                     pan: .left,
                                                     extras: Extras(elements: [Extra(name: "auto")]))]

        #expect(PanMap<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func hasExtras_withoutExtras() {
        let entries = [PanMap<ScoreTime>.StoredEntry(time: 1, pan: .left, extras: nil)]

        #expect(!PanMap<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func insertionIndex_empty() {
        let map = PanMap<ScoreTime>()

        #expect(map.insertionIndex(for: 1) == 0)
    }

    @Test
    func insertionIndex_middle() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 1, pan: .left)
        map.insert(time: 3, pan: .right)

        #expect(map.insertionIndex(for: 2) == 1)
    }

    @Test
    func trimmed_cutsARampAtBothEdges() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: Pan(horizontal: -40))
        map.insert(time: 8, pan: Pan(horizontal: 40))

        let trimmed = map.trimmed(to: 2...6)

        #expect(trimmed.map(\.time) == [2, 6])
        #expect(trimmed.map(\.pan) == [Pan(horizontal: -20), Pan(horizontal: 20)])
        #expect(trimmed[4 as ScoreTime] == map[4 as ScoreTime])
    }

    @Test
    func trimmed_empty_staysEmpty() {
        #expect(PanMap<ScoreTime>().trimmed(to: 1...2).isEmpty)
    }

    @Test
    func trimmed_keepsWhatLiesWithin() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: .right)
        map.insert(time: 1, pan: .left)
        map.insert(time: 2, pan: .right)
        map.insert(time: 5, pan: .left)

        #expect(map.trimmed(to: 1...2).map(\.pan) == [.left, .right])
    }

    @Test
    func trimmed_positionInForce_isEnteredAtTheStartOnly() {
        var map = PanMap<ScoreTime>()

        map.insert(time: 0, pan: .left)

        let trimmed = map.trimmed(to: 1...2)

        #expect(trimmed.map(\.time) == [1])
        #expect(trimmed.map(\.pan) == [.left])
    }
}
