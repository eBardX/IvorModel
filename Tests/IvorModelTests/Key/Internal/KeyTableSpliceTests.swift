// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct KeyTableSpliceTests {
}

// MARK: -

extension KeyTableSpliceTests {
    @Test
    func replaceEntries_bringsTheKeyInEffectAndResumes() throws {
        var table = try makeKeyTable([(0, 0), (5, 4), (8, 1)])

        try table.replaceEntries(within: 2..<5, of: makeKeyTable([(0, -1), (3, -2), (5, -3)]), movedBy: later(2))

        #expect(table.map(\.time) == [0, 4, 5, 7, 8])
        #expect(table.map(\.key) == [key(0), key(-1), key(-2), key(4), key(1)])
    }

    @Test
    func replaceEntries_keepsExtrasAndRenewsIdentities() throws {
        var other = KeyTable<ScoreTime>()
        var table = try makeKeyTable([(0, 0)])
        let otherID = try other.insert(time: 1, key: key(0), extras: sampleExtras("a"))

        table.replaceEntries(within: 1..<2, of: other, movedBy: later(1))

        #expect(table.map(\.time) == [0, 2])
        #expect(table.map(\.extras) == [nil, sampleExtras("a")])
        #expect(table.hasExtras)
        #expect(!table.map(\.entryID).contains(otherID))
    }

    @Test
    func replaceEntries_noKeyAfterwards_carriesOn() throws {
        var table = KeyTable<ScoreTime>()

        try table.replaceEntries(within: 2..<3, of: makeKeyTable([(0, 2)]), movedBy: earlier(2))

        #expect(table.map(\.time) == [0])
        #expect(table.map(\.key) == [key(2)])
    }

    @Test
    func replaceEntries_nothingToBring_changesNothing() throws {
        let original = try makeKeyTable([(0, 0), (3, 1)])
        var table = original

        try table.replaceEntries(within: 2..<4, of: makeKeyTable([(4, 5)]), movedBy: later(1))

        #expect(table == original)
    }

    @Test
    func replaceEntries_sameKey_addsNothing() throws {
        let original = try makeKeyTable([(0, 3)])
        var table = original

        table.replaceEntries(within: 2..<4, of: original, movedBy: later(1))

        #expect(table == original)
    }
}
