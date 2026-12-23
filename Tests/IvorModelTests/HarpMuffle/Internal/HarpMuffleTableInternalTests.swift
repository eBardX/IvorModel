// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct HarpMuffleTableInternalTests {
}

// MARK: -

extension HarpMuffleTableInternalTests {
    private typealias Table = HarpMuffleTable<ScoreTime>

    @Test
    func mappingStrings_keepsAMuffleItCantMap() throws {
        var table = Table()
        let strings = try HarpMuffle(parsing: "D3")

        table.insert(time: 1, muffle: strings)
        table.insert(time: 2, muffle: .all)

        let mapped = table.mappingStrings { _ in nil }

        #expect(mapped.map(\.muffle) == [strings, .all])
        #expect(mapped.map(\.entryID) == table.map(\.entryID))
    }

    @Test
    func mapTimes_keepsIdentitiesAndMuffles() throws {
        var table = Table()

        table.insert(time: 1, muffle: .all)
        table.insert(time: 2, muffle: .bassWire)

        let wallTimes: [ScoreTime: WallTime] = try [1: #require(WallTime(numberValue: 2)),
                                                    2: #require(WallTime(numberValue: 4))]
        let mapped = table.mapTimes { wallTimes[$0] ?? .zero }

        #expect(mapped.map(\.entryID) == table.map(\.entryID))
        #expect(mapped.map(\.time.numberValue) == [2, 4])
        #expect(mapped.map(\.muffle) == [.all, .bassWire])
    }

    @Test
    func resolved_sortsStablyAndFoldsIdenticalNeighbors() {
        let entries = [Table.StoredEntry(time: 2, muffle: .all, extras: nil),
                       Table.StoredEntry(time: 1, muffle: .bassWire, extras: nil),
                       Table.StoredEntry(time: 2, muffle: .all, extras: nil),
                       Table.StoredEntry(time: 2, muffle: .bassWire, extras: nil)]

        let resolved = Table.resolved(entries)

        #expect(resolved.map(\.time) == [1, 2, 2])
        #expect(resolved.map(\.muffle) == [.bassWire, .all, .bassWire])
    }

    @Test
    func trimmed_keepsOnlyWhatLiesWithin() {
        var table = Table()

        for time: ScoreTime in [0, 1, 2, 3, 4] {
            table.insert(time: time, muffle: .all)
        }

        #expect(table.trimmed(to: 1...3).map(\.time) == [1, 2, 3])
        #expect(Table().trimmed(to: 1...3).isEmpty)
    }
}
