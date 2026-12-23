// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct HarpPedalTableSimplifyTests {
}

// MARK: -

extension HarpPedalTableSimplifyTests {
    private typealias TableSB = HarpPedalTable<ScoreTime>

    @Test
    func simplify_empty() {
        var table = TableSB()

        #expect(table.simplify().isEmpty)
        #expect(table.isEmpty)
    }

    @Test
    func simplify_keepsEntriesWithExtras() {
        var table = TableSB()

        table.insert(time: 0, pedals: HarpPedalFixture.fSharp)

        let tagged = table.insert(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: HarpPedalFixture.extras).entryID

        #expect(table.simplify().isEmpty)
        #expect(table.map(\.entryID).contains(tagged))
    }

    @Test
    func simplify_nothingToRemove() {
        var table = HarpPedalFixture.makeTable()

        #expect(table.simplify().isEmpty)
        #expect(table == HarpPedalFixture.makeTable())
    }

    @Test
    func simplify_removesRepeats() {
        var table = HarpPedalFixture.makeTable()

        let entryIDs = table.map(\.entryID)

        table.update(entryID: entryIDs[1], pedals: .allNatural)
        table.update(entryID: entryIDs[2], pedals: .allNatural)

        #expect(table.simplify() == [entryIDs[1], entryIDs[2]])
        #expect(table.map(\.entryID) == [entryIDs[0]])
    }

    @Test
    func simplify_repeatComparesWithKeptSetting() {
        var table = HarpPedalFixture.makeTable()

        let entryIDs = table.map(\.entryID)

        //
        // All natural, F♯, F♯: only the third repeats the setting in force.
        //
        table.update(entryID: entryIDs[2], pedals: HarpPedalFixture.fSharp)

        #expect(table.simplify() == [entryIDs[2]])
        #expect(table.map(\.time) == [0, 2])
    }
}
