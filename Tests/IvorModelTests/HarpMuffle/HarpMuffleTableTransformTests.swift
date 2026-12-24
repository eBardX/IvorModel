// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct HarpMuffleTableTransformTests {
}

// MARK: -

extension HarpMuffleTableTransformTests {
    private typealias Table = HarpMuffleTable<ScoreTime>

    @Test
    func augment_errors() {
        var table = muffleTable()

        #expect(throws: Table.Error.invalidAugmentationFactor(frac(1, 2))) {
            try table.augment(by: frac(1, 2))
        }

        #expect(throws: Table.Error.invalidAnchor) {
            try table.augment(by: 2, anchor: 2)
        }
    }

    @Test
    func augment_factorOfOne_changesNothing() throws {
        let original = muffleTable()
        var table = original

        try table.augment(by: 1)

        #expect(table == original)
    }

    @Test
    func augment_nilAnchorUsesOwnRange() throws {
        var table = muffleTable()

        try table.augment(by: 2)

        #expect(table.map(\.time) == [scoreTime(frac(1, 2)), scoreTime(frac(5, 2))])
    }

    @Test
    func augment_scalesTimes() throws {
        var table = muffleTable()

        try table.augment(by: 2, anchor: 0)

        #expect(table.map(\.time) == [1, 3])
        #expect(table.map(\.muffle) == [.bassWire, .all])
    }

    @Test
    func augment_selectedEntriesOnly() throws {
        var table = muffleTable()
        let allID = try #require(table.last?.entryID)

        try table.augment(by: 2, anchor: 0, entryIDs: [allID])

        #expect(table.map(\.time) == [scoreTime(frac(1, 2)), 3])
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var table = HarpMuffleTable<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        table.insert(time: 0, muffle: .bassWire)
        table.insert(time: lastTime, muffle: .all)

        let original = table

        #expect(throws: HarpMuffleTable<WallTime>.Error.augmentFailure(lastTime)) {
            try table.augment(by: 8)
        }

        #expect(table == original)
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        let original = muffleTable()
        var table = original

        try table.diminish(by: 1)

        #expect(table == original)
    }

    @Test
    func diminish_scalesTimes() throws {
        var table = muffleTable()

        try table.diminish(by: 2, anchor: 0)

        #expect(table.map(\.time) == [scoreTime(frac(1, 4)), scoreTime(frac(3, 4))])

        #expect(throws: Table.Error.invalidDiminutionFactor(frac(1, 2))) {
            try table.diminish(by: frac(1, 2))
        }
    }

    @Test
    func move_keepsExtras() throws {
        var table = Table()

        table.insert(time: 1, muffle: .bassWire, extras: sampleExtras("x"))

        try table.move(by: DirectedDuration(duration: scoreDuration(1), direction: .forward))

        #expect(table.map(\.time) == [2])
        #expect(table.first?.extras == sampleExtras("x"))
    }

    @Test
    func move_movesTimesAndKeepsIdentities() throws {
        var table = muffleTable()
        let entryIDs = table.map(\.entryID)

        try table.move(by: DirectedDuration(duration: scoreDuration(1), direction: .forward))

        #expect(table.map(\.time) == [scoreTime(frac(3, 2)), scoreTime(frac(5, 2))])
        #expect(table.map(\.entryID) == entryIDs)

        #expect(throws: Table.Error.moveFailure(scoreTime(frac(3, 2)))) {
            try table.move(by: DirectedDuration(duration: scoreDuration(2), direction: .backward))
        }
    }

    @Test
    func quantize_snapsTimes() throws {
        var table = muffleTable()

        try table.quantize(using: ScoreQuantizer(factors: [1]))

        #expect(table.map(\.time).allSatisfy { $0.numberValue.isInteger })
        #expect(table.count == 2)
    }

    @Test
    func reverse_mirrorsTimesAndSwapsEntriesAtOneTime() throws {
        var table = muffleTable()

        table.insert(time: scoreTime(frac(3, 2)), muffle: .bassWire)

        try table.reverse(within: 0...2)

        #expect(table.map(\.time) == [scoreTime(frac(1, 2)), scoreTime(frac(1, 2)), scoreTime(frac(3, 2))])
        #expect(table.map(\.muffle) == [.bassWire, .all, .bassWire])

        #expect(throws: Table.Error.invalidAnchor) {
            try table.reverse(within: 1...2)
        }
    }

    @Test
    func reverse_nilTimeRangeUsesOwnRange() throws {
        var table = muffleTable()

        try table.reverse()

        #expect(table.map(\.time) == [scoreTime(frac(1, 2)), scoreTime(frac(3, 2))])
        #expect(table.map(\.muffle) == [.all, .bassWire])
    }
}
