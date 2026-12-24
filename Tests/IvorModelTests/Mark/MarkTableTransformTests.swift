// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct MarkTableTransformTests {
}

// MARK: -

extension MarkTableTransformTests {
    private typealias Table = MarkTable<ScoreTime>

    @Test
    func augment_errors() {
        var table = markedTable()

        #expect(throws: Table.Error.invalidAugmentationFactor(frac(1, 2))) {
            try table.augment(by: frac(1, 2))
        }

        #expect(throws: Table.Error.invalidAnchor) {
            try table.augment(by: 2, anchor: 2)
        }
    }

    @Test
    func augment_factorOfOne_changesNothing() throws {
        let original = markedTable()
        var table = original

        try table.augment(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_scalesTimesAndSpans() throws {
        var table = markedTable()

        try table.augment(by: 2)

        #expect(table.map(\.time) == [1, 3])
        #expect(table.map(\.mark) == [fermataMark(scoreDuration(frac(1, 2))), .caesura(nil)])
    }

    @Test
    func augment_selectedEntriesOnly() throws {
        var table = markedTable()
        let caesuraID = try #require(table.last?.entryID)

        try table.augment(by: 2, anchor: 0, entryIDs: [caesuraID])

        #expect(table.map(\.time) == [1, 4])
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var table = MarkTable<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        table.insert(time: 0, mark: .caesura(nil))
        table.insert(time: lastTime, mark: .caesura(nil))

        let original = table

        #expect(throws: MarkTable<WallTime>.Error.augmentFailure(lastTime)) {
            try table.augment(by: 8)
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        let original = markedTable()
        var table = original

        try table.diminish(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func diminish_invalidFactorThrows() {
        var table = markedTable()

        #expect(throws: Table.Error.invalidDiminutionFactor(frac(1, 2))) {
            try table.diminish(by: frac(1, 2))
        }
    }

    @Test
    func diminish_scalesTimesAndSpans() throws {
        var table = markedTable()

        try table.diminish(by: 2, anchor: 0)

        #expect(table.map(\.time) == [scoreTime(frac(1, 2)), 1])
        #expect(table.first?.mark == fermataMark(scoreDuration(frac(1, 8))))
    }

    @Test
    func move_keepsExtras() throws {
        var table = Table()

        table.insert(time: 1, mark: .caesura(nil), extras: sampleExtras("x"))

        try table.move(by: DirectedDuration(duration: scoreDuration(1), direction: .forward))

        #expect(table.map(\.time) == [2])
        #expect(table.first?.extras == sampleExtras("x"))
    }

    @Test
    func move_keepsSpans() throws {
        var table = markedTable()

        try table.move(by: DirectedDuration(duration: scoreDuration(1), direction: .forward))

        #expect(table.map(\.time) == [2, 3])
        #expect(table.first?.mark == fermataMark(scoreDuration(frac(1, 4))))

        #expect(throws: Table.Error.moveFailure(2)) {
            try table.move(by: DirectedDuration(duration: scoreDuration(3), direction: .backward))
        }
    }

    @Test
    func quantize_collapsedSpanEndsOnTheGrid() throws {
        var table = Table()

        table.insert(time: 0, mark: fermataMark(scoreDuration(frac(1, 100))))

        try table.quantize(using: ScoreQuantizer(factors: [16, 12]))

        #expect(table.first?.mark == fermataMark(scoreDuration(frac(1, 16))))
    }

    @Test
    func quantize_snapsTimesAndSpanEnds() throws {
        let quantizer = try ScoreQuantizer(factors: [2])
        let start = scoreTime(frac(1, 3))
        let end = scoreTime(frac(5, 3))
        var table = Table()

        table.insert(time: start, mark: fermataMark(end - start))
        table.insert(time: 1, mark: fermataMark(scoreDuration(frac(1, 1_000))))

        table.quantize(using: quantizer)

        let newStart = quantizer.quantize(start)

        #expect(table.map(\.time) == [newStart, 1].sorted())
        #expect(table.first { $0.time == newStart }?.mark == fermataMark(quantizer.quantize(end) - newStart))
        //
        // A span that snaps to nothing ends at the next grid point:
        //
        #expect(table.first { $0.time == 1 }?.mark == fermataMark(quantizer.gridUnit))
    }

    @Test
    func reverse_errors() {
        var table = markedTable()

        #expect(throws: Table.Error.invalidAnchor) {
            try table.reverse(within: 2...3)
        }
    }

    @Test
    func reverse_mirrorsSpansAndMoments() throws {
        var table = Table()

        table.insert(time: 0, mark: fermataMark(scoreDuration(1)))
        table.insert(time: 3, mark: .caesura(nil))

        try table.reverse(within: 0...4)

        //
        // The fermata over 0…1 mirrors to 3…4; the caesura at 3 to 1.
        //
        #expect(table.map(\.time) == [1, 3])
        #expect(table.map(\.mark) == [.caesura(nil), fermataMark(scoreDuration(1))])
    }

    @Test
    func reverse_nilTimeRangeUsesOwnRangeWithSpans() throws {
        var table = Table()

        table.insert(time: 1, mark: .caesura(nil))
        table.insert(time: 2, mark: fermataMark(scoreDuration(2)))

        try table.reverse()

        //
        // The range is 1…4, so the fermata over 2…4 mirrors to 1…3, and the caesura at 1 to 4.
        //
        #expect(table.map(\.time) == [1, 4])
        #expect(table.map(\.mark) == [fermataMark(scoreDuration(2)), .caesura(nil)])
    }

    @Test
    func timeRange_includesFermataEnds() {
        var table = Table()

        #expect(table.timeRange == nil)

        table.insert(time: 1, mark: fermataMark(scoreDuration(3)))
        table.insert(time: 2, mark: .caesura(nil))

        #expect(table.timeRange == 1...4)
    }
}
