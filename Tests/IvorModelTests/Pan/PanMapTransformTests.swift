// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct PanMapTransformTests {
}

// MARK: -

extension PanMapTransformTests {
    private typealias PanMapSB = PanMap<ScoreTime>

    @Test
    func augment_entryIDsRestrictsAffectedEntries() throws {
        var map = PanMapSB()

        let entryID1 = map.insert(time: 0, pan: .center).entryID

        map.insert(time: 4, pan: .left)

        try map.augment(by: Number(2), entryIDs: [entryID1])

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 4])
    }

    @Test
    func augment_factorOfOne_changesNothing() throws {
        var table = PanMapSB()

        table.insert(time: 1, pan: .left)
        table.insert(time: 3, pan: .right)

        let original = table

        try table.augment(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_invalidAnchorThrows() {
        var map = PanMapSB()

        map.insert(time: 2, pan: .center)

        #expect(throws: PanMapSB.Error.invalidAnchor) {
            try map.augment(by: Number(2), anchor: 3)
        }
    }

    @Test
    func augment_invalidFactor() {
        var map = PanMapSB()

        #expect(throws: PanMapSB.Error.self) {
            try map.augment(by: Number(0))
        }
    }

    @Test
    func augment_nilAnchorWithEntryIDsUsesSelectedRange() throws {
        var map = PanMapSB()

        map.insert(time: 0, pan: .center)

        let entryID10 = map.insert(time: 10, pan: .left).entryID
        let entryID14 = map.insert(time: 14, pan: .right).entryID

        try map.augment(by: Number(2), entryIDs: [entryID10, entryID14])

        var time10: ScoreTime?
        var time14: ScoreTime?

        for entry in map {
            if entry.entryID == entryID10 {
                time10 = entry.time
            }

            if entry.entryID == entryID14 {
                time14 = entry.time
            }
        }

        //
        // Anchored to the selected entries' own low bound (10), not the whole map's
        // (0), so the selected entry at 10 stays put while the one at 14 stretches
        // relative to it:
        //
        #expect(time10 == 10)
        #expect(time14 == 18)
    }

    @Test
    func augment_scalesTimes() throws {
        var map = PanMapSB()

        map.insert(time: 1, pan: .left)
        map.insert(time: 3, pan: .right)

        try map.augment(by: Number(2))

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [1, 5])
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var map = PanMap<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        map.insert(time: 0, pan: .left)
        map.insert(time: 1, pan: .center)
        map.insert(time: lastTime, pan: .right)

        let original = map

        #expect(throws: PanMap<WallTime>.Error.augmentFailure(lastTime)) {
            try map.augment(by: 8)
        }

        #expect(Array(map) == Array(original))
    }

    @Test
    func augment_unknownEntryID_changesNothing() throws {
        var table = PanMapSB()

        table.insert(time: 1, pan: .left)
        table.insert(time: 3, pan: .right)

        let original = table

        try table.augment(by: 2, entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_validAnchorDoesNotThrow() throws {
        var map = PanMapSB()

        map.insert(time: 2, pan: .center)

        try map.augment(by: Number(2), anchor: 2)

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times == [2])
    }

    @Test
    func diminish_entryIDsRestrictsAffectedEntries() throws {
        var table = PanMapSB()

        table.insert(time: 0, pan: .right)

        let entryID2 = table.insert(time: 2, pan: .left).entryID
        let entryID6 = table.insert(time: 6, pan: .right).entryID

        table.insert(time: 8, pan: .left)

        try table.diminish(by: 2, entryIDs: [entryID2, entryID6])

        #expect(table.map(\.time) == [0, 2, 4, 8])
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        var table = PanMapSB()

        table.insert(time: 1, pan: .left)
        table.insert(time: 3, pan: .right)

        let original = table

        try table.diminish(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func diminish_invalidFactor() {
        var map = PanMapSB()

        #expect(throws: PanMapSB.Error.self) {
            try map.diminish(by: Number(0))
        }
    }

    @Test
    func diminish_scalesTimes() throws {
        var map = PanMapSB()

        map.insert(time: 2, pan: .left)
        map.insert(time: 6, pan: .right)

        try map.diminish(by: Number(2))

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [2, 4])
    }

    @Test
    func diminish_unknownEntryID_changesNothing() throws {
        var table = PanMapSB()

        table.insert(time: 1, pan: .left)
        table.insert(time: 3, pan: .right)

        let original = table

        try table.diminish(by: 2, entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func move_beforeZero_throwsAndLeavesTheTableUnchanged() {
        var table = PanMapSB()

        table.insert(time: 1, pan: .left)
        table.insert(time: 3, pan: .right)

        let original = table

        #expect(throws: PanMapSB.Error.moveFailure(1)) {
            try table.move(by: DirectedDuration(duration: 2, direction: .backward))
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func move_entryIDsRestrictsAffectedEntries() throws {
        var map = PanMapSB()

        let entryID1 = map.insert(time: 0, pan: .center).entryID

        map.insert(time: 4, pan: .left)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try map.move(by: directedDuration, entryIDs: [entryID1])

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [2, 4])
    }

    @Test
    func move_shiftsTimes() throws {
        var map = PanMapSB()

        map.insert(time: 0, pan: .center)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try map.move(by: directedDuration)

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times == [2])
    }

    @Test
    func move_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var map = PanMap<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        map.insert(time: 0, pan: .left)
        map.insert(time: 1, pan: .center)
        map.insert(time: lastTime, pan: .right)

        let original = map

        #expect(throws: PanMap<WallTime>.Error.moveFailure(lastTime)) {
            try map.move(by: DirectedDuration(duration: WallDuration(UInt.max - 1), direction: .forward))
        }

        #expect(Array(map) == Array(original))
    }

    @Test
    func quantize_entryIDsRestrictsAffectedEntries() throws {
        var map = PanMapSB()

        let entryID1 = map.insert(time: 0.49, pan: .center).entryID
        let entryID2 = map.insert(time: 4.49, pan: .left).entryID

        let quantizer = try ScoreQuantizer(factors: [1])

        map.quantize(using: quantizer, entryIDs: [entryID1])

        var timesByID: [EntryID: ScoreTime] = [:]

        for entry in map {
            timesByID[entry.entryID] = entry.time
        }

        #expect(timesByID[entryID1] == 0)
        #expect(timesByID[entryID2] == ScoreTime(4.49))
    }

    @Test
    func quantize_snapsTimesToGrid() throws {
        var map = PanMapSB()

        map.insert(time: 0.49, pan: .center)
        map.insert(time: 3.6, pan: .left)

        let quantizer = try ScoreQuantizer(factors: [1])

        map.quantize(using: quantizer)

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 4])
    }

    @Test
    func reverse_empty_changesNothing() throws {
        var table = PanMapSB()

        try table.reverse(within: ScoreTime(0)...4)

        #expect(table.isEmpty)
    }

    @Test
    func reverse_entryIDsSelectionIsSelfContained() throws {
        var map = PanMapSB()

        map.insert(time: 0, pan: .center)

        let phraseID1 = map.insert(time: 10, pan: .left).entryID
        let phraseID2 = map.insert(time: 12, pan: .right).entryID

        map.insert(time: 20, pan: .center)

        try map.reverse(entryIDs: [phraseID1, phraseID2])

        var phraseTimes: [ScoreTime] = []

        for entry in map {
            if entry.entryID == phraseID1 || entry.entryID == phraseID2 {
                phraseTimes.append(entry.time)
            }
        }

        //
        // Mirrored around its own bounds (10...12), not the whole map's (0...20), so
        // the phrase lands back within its own span rather than somewhere else
        // entirely:
        //
        #expect(phraseTimes.sorted() == [10, 12])

        var allTimes: [ScoreTime] = []

        for entry in map {
            allTimes.append(entry.time)
        }

        //
        // The entries outside the selection are untouched:
        //
        #expect(allTimes.sorted() == [0, 10, 12, 20])
    }

    @Test
    func reverse_invalidAnchorThrows() {
        var map = PanMapSB()

        map.insert(time: 0, pan: .left)
        map.insert(time: 2, pan: .right)

        #expect(throws: PanMapSB.Error.invalidAnchor) {
            try map.reverse(within: ScoreTime(1)...3)
        }
    }

    @Test
    func reverse_mirrorsTimes() throws {
        var map = PanMapSB()

        map.insert(time: 0, pan: .left)
        map.insert(time: 2, pan: .right)

        try map.reverse()

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 2])
    }

    @Test
    func reverse_stepPairReversesWithItsSegments() throws {
        //
        // A step is two entries at the same time: the old value, then the new one
        // (the last entry at a time wins). Reversing .left 0–4, .right 4–8 must give
        // .right 0–4, .left 4–8: the pair at 4 swaps order, and both segments stay flat
        // rather than turning into glides.
        //
        var map = PanMapSB()

        map.insert(time: 0, pan: .left)
        map.insert(time: 4, pan: .left)
        map.insert(time: 4, pan: .right)
        map.insert(time: 8, pan: .right)

        try map.reverse()

        var times: [ScoreTime] = []
        var values: [Pan] = []

        for entry in map {
            times.append(entry.time)
            values.append(entry.pan)
        }

        #expect(times == [0, 4, 4, 8])
        #expect(values == [.right, .right, .left, .left])
        #expect(map[2] == .right)
        #expect(map[4] == .left)
        #expect(map[6] == .left)
    }

    @Test
    func reverse_unknownEntryID_changesNothing() throws {
        var table = PanMapSB()

        table.insert(time: 1, pan: .left)
        table.insert(time: 3, pan: .right)

        let original = table

        try table.reverse(entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func reverse_validAnchorDoesNotThrow() throws {
        var map = PanMapSB()

        map.insert(time: 0, pan: .left)
        map.insert(time: 2, pan: .right)

        try map.reverse(within: ScoreTime(0)...2)

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 2])
    }
}
