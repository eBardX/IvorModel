// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct PedalTableInternalTests {
    private let downLevel = Pedal.Level.down
    private let upLevel = Pedal.Level.up
}

// MARK: -

extension PedalTableInternalTests {
    @Test
    func deduplicated_empty() {
        #expect(PedalTable<ScoreTime>.deduplicated([]).isEmpty)
    }

    @Test
    func deduplicated_foldsOnlyNeighbors() {
        let first = PedalTable<ScoreTime>.StoredEntry(time: 1, level: .down, extras: nil)
        let duplicate = PedalTable<ScoreTime>.StoredEntry(time: 1, level: .down, extras: nil)
        let up = PedalTable<ScoreTime>.StoredEntry(time: 1, level: .up, extras: nil)
        let repress = PedalTable<ScoreTime>.StoredEntry(time: 1, level: .down, extras: nil)
        let result = PedalTable<ScoreTime>.deduplicated([first, duplicate, up, repress])

        #expect(result.map(\.entryID) == [first.entryID, up.entryID, repress.entryID])
    }

    @Test
    func firstIndex_entryID_found() throws {
        var table = PedalTable<ScoreTime>()
        var foundEntryID: EntryID?

        table.insert(time: 1, level: downLevel)

        for entry in table {
            foundEntryID = entry.entryID
        }

        #expect(try table.firstIndex(entryID: #require(foundEntryID)) == 0)
    }

    @Test
    func firstIndex_entryID_notFound() {
        let table = PedalTable<ScoreTime>()
        let position = table.firstIndex(entryID: EntryID())

        #expect(position == nil)
    }

    @Test
    func hasExtras_withExtras() {
        let entries = [PedalTable<ScoreTime>.StoredEntry(time: 1,
                                                         level: downLevel,
                                                         extras: Extras(elements: [Extra(name: "muted")]))]

        #expect(PedalTable<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func hasExtras_withoutExtras() {
        let entries = [PedalTable<ScoreTime>.StoredEntry(time: 1, level: downLevel, extras: nil)]

        #expect(!PedalTable<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func insertionIndex_empty() {
        let table = PedalTable<ScoreTime>()

        #expect(table.insertionIndex(for: 1) == 0)
    }

    @Test
    func insertionIndex_middle() {
        var table = PedalTable<ScoreTime>()

        table.insert(time: 1, level: downLevel)
        table.insert(time: 3, level: upLevel)

        #expect(table.insertionIndex(for: 2) == 1)
    }

    @Test
    func trimmed_carriesALiftThroughToUp() {
        let half = Pedal.Level(Number(numerator: 1, denominator: 2))
        var table = PedalTable<ScoreTime>()

        table.insert(time: 2, level: downLevel)
        table.insert(time: 5, level: half)
        table.insert(time: 6, level: upLevel)
        table.insert(time: 7, level: downLevel)
        table.insert(time: 8, level: upLevel)

        let trimmed = table.trimmed(to: 1...4)

        #expect(trimmed.map(\.time) == [2, 5, 6])
        #expect(trimmed.map(\.level) == [downLevel, half, upLevel])
    }

    @Test
    func trimmed_empty_staysEmpty() {
        #expect(PedalTable<ScoreTime>().trimmed(to: 1...2).isEmpty)
    }

    @Test
    func trimmed_pressUnderWay_isEnteredAtTheStart() {
        let extras = Extras(elements: [Extra(name: "tag")])
        var table = PedalTable<ScoreTime>()

        table.insert(time: 0, level: downLevel, extras: extras)
        table.insert(time: 2, level: upLevel)

        let trimmed = table.trimmed(to: 1...3)

        #expect(trimmed.map(\.time) == [1, 2])
        #expect(trimmed.map(\.level) == [downLevel, upLevel])
        #expect(trimmed.first?.extras == extras)
    }

    @Test
    func trimmed_repedalAtAnEdge_isKeptInOrder() {
        let table = makeRepedaledPedalTable()

        #expect(table.trimmed(to: 3...4).map(\.time) == [3, 3, 5])
        #expect(table.trimmed(to: 3...4).map(\.level) == [upLevel, downLevel, upLevel])
        #expect(table.trimmed(to: 2...3).map(\.time) == [2, 3, 3, 5])
    }

    @Test
    func trimmed_up_entersNothing() {
        var table = PedalTable<ScoreTime>()

        table.insert(time: 0, level: downLevel)
        table.insert(time: 1, level: upLevel)
        table.insert(time: 6, level: downLevel)

        #expect(table.trimmed(to: 2...5).isEmpty)
    }
}
