// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct MeterTableSpliceTests {
}

// MARK: -

extension MeterTableSpliceTests {
    @Test
    func replaceEntries_atZeroFromMidBar_startsWithAPickup() throws {
        var table = MeterTable()

        try table.replaceEntries(within: 0..<2,
                                 with: makeMeterTable([(0, "4/4")]),
                                 from: scoreTime(frac(3, 4)))

        #expect(summary(of: table) == ["4/4@0"])
        #expect(table.pickup == scoreDuration(frac(1, 4)))
    }

    @Test
    func replaceEntries_atZeroFromZero_bringsThePickup() throws {
        let other = try makeMeterTable([(0, "3/4"), (4, "2/4")], pickup: frac(1, 4))
        var table = try makeMeterTable([(0, "4/4")])

        table.replaceEntries(within: 0..<3, with: other, from: 0)

        #expect(summary(of: table) == ["3/4@0", "4/4@3"])
        #expect(table.pickup == other.pickup)
    }

    @Test
    func replaceEntries_beforeALaterMeter_resumesOnItsNextBarline() throws {
        let original = try makeMeterTable([(0, "4/4"), (3, "3/4")])
        var table = original

        try table.replaceEntries(within: 1..<5, with: makeMeterTable([(0, "2/4")]), from: 0)

        #expect(summary(of: table) == ["4/4@0", "2/4@1", "3/4@21/4"])
        expectSameBarlines(original, table, from: scoreTime(frac(21, 4)), to: 12)
    }

    @Test
    func replaceEntries_bringsThePulse_andResumesItsOwn() throws {
        var table = try makePulsedMeterTable("7/8", Fixtures.pulse322)

        try table.replaceEntries(within: 0..<scoreTime(frac(7, 4)), with: makePulsedMeterTable("7/8", Fixtures.pulse223), from: 0)

        #expect(table.map(\.customPulse) == [Fixtures.pulse223, Fixtures.pulse322])
        #expect(table.map(\.scoreTime) == [0, scoreTime(frac(7, 4))])
    }

    @Test
    func replaceEntries_freeMeter_beginsAndResumesAtTheEnds() throws {
        let free = try makeMeterTable([(0, "free")])
        let metered = try makeMeterTable([(0, "4/4")])
        var freeTable = free
        var meteredTable = metered
        var unchanged = free

        freeTable.replaceEntries(within: 1..<2, with: metered, from: 0)
        meteredTable.replaceEntries(within: scoreTime(frac(3, 2))..<scoreTime(frac(5, 2)), with: free, from: 1)
        unchanged.replaceEntries(within: 1..<2, with: free, from: 3)

        #expect(summary(of: freeTable) == ["free@0", "4/4@1", "free@2"])
        #expect(summary(of: meteredTable) == ["4/4@0", "free@3/2", "4/4@3"])
        #expect(unchanged == free)
    }

    @Test
    func replaceEntries_fromAPickup_startsAfterIt() throws {
        var table = try makeMeterTable([(0, "4/4")])

        try table.replaceEntries(within: 1..<2,
                                 with: makeMeterTable([(0, "3/4")], pickup: frac(1, 4)),
                                 from: 0)

        #expect(summary(of: table) == ["4/4@0", "3/4@5/4", "4/4@2"])
    }

    @Test
    func replaceEntries_fromMidBar_startsAtTheNextBarline() throws {
        var table = try makeMeterTable([(0, "4/4")])

        try table.replaceEntries(within: 2..<4, with: makeMeterTable([(0, "3/4")]), from: 2)

        #expect(summary(of: table) == ["4/4@0", "3/4@9/4", "4/4@4"])
    }

    @Test
    func replaceEntries_intoAPickup_shortensIt() throws {
        var table = try makeMeterTable([(0, "4/4")], pickup: frac(3, 4))

        try table.replaceEntries(within: scoreTime(frac(1, 2))..<1, with: makeMeterTable([(0, "3/4")]), from: 0)

        #expect(summary(of: table) == ["4/4@0", "3/4@1/2", "4/4@7/4"])
        #expect(table.pickup == scoreDuration(frac(1, 2)))
    }

    @Test
    func replaceEntries_keepsExtrasAndRenewsIdentities() throws {
        var other = MeterTable()
        var table = try makeMeterTable([(0, "4/4")])
        let oldIDs = table.map(\.entryID)

        let otherIDs = try [other.insert(scoreTime: 0, meter: meter("4/4"), extras: sampleExtras("a")),
                            other.insert(scoreTime: 1, meter: meter("3/4"), extras: sampleExtras("b"))]

        table.replaceEntries(within: 2..<4, with: other, from: 0)

        #expect(summary(of: table) == ["4/4@0", "4/4@2", "3/4@3", "4/4@4"])
        #expect(table.map(\.extras) == [nil, sampleExtras("a"), sampleExtras("b"), nil])
        #expect(table.hasExtras)
        #expect(table.first?.entryID == oldIDs.first)
        #expect(Set(table.map(\.entryID)).isDisjoint(with: otherIDs))
    }

    //
    // Whatever the two grids, this table's barlines before the range and after its own next one
    // stay where they were, and between them are only the other's.
    //
    @Test
    func replaceEntries_keepsTheBarlinesOutside() throws {
        let original = try makeMeterTable([(0, "4/4"), (3, "3/4"), (6, "5/8")], pickup: frac(1, 4))
        let other = try makeMeterTable([(0, "3/4"), (frac(9, 4), "2/4")], pickup: frac(1, 2))

        for lower in 1..<16 {
            for length in 1..<16 {
                for start in 0..<8 {
                    let range = scoreTime(frac(lower, 4))..<scoreTime(frac(lower + length, 4))
                    var table = original

                    table.replaceEntries(within: range, with: other, from: scoreTime(frac(start, 4)))

                    let oldBarlines = original.bars(overlapping: 0..<12).map(\.range.lowerBound)
                    let resumption = try #require(oldBarlines.first { $0 >= range.upperBound })

                    expectSameBarlines(original, table, from: 0, to: range.lowerBound)
                    expectSameBarlines(original, table, from: resumption, to: 12)
                    #expect(table.meter(at: resumption) == original.meter(at: resumption))
                }
            }
        }
    }

    @Test
    func replaceEntries_noMeterAfterwards_carriesOn() throws {
        var table = MeterTable()

        try table.replaceEntries(within: 1..<2, with: makeMeterTable([(0, "3/4")]), from: 0)

        #expect(summary(of: table) == ["3/4@1"])
    }

    @Test
    func replaceEntries_nothingToBring_changesNothing() throws {
        let original = try makeMeterTable([(0, "3/4")])
        var table = original

        //
        // Inside one bar, and before the first entry.
        //
        try table.replaceEntries(within: 2..<scoreTime(frac(5, 2)),
                                 with: makeMeterTable([(0, "4/4")]),
                                 from: scoreTime(frac(1, 4)))
        try table.replaceEntries(within: 2..<3, with: makeMeterTable([(4, "4/4")]), from: 2)
        table.replaceEntries(within: 2..<3, with: MeterTable(), from: 2)

        #expect(table == original)
    }

    @Test
    func replaceEntries_sameBars_changesNothing() throws {
        let original = try makeMeterTable([(0, "4/4")])
        var table = original

        table.replaceEntries(within: 2..<scoreTime(frac(7, 2)), with: original, from: 1)

        #expect(table == original)
    }
}
