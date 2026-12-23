// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct DynamicMapTransformTests {
}

// MARK: -

extension DynamicMapTransformTests {
    private typealias DynamicMapSB = DynamicMap<ScoreTime>

    @Test
    func augment_entryIDsRestrictsAffectedEntries() throws {
        var map = DynamicMapSB()

        let entryID1 = map.insert(time: 0, dynamic: .mp).entryID

        map.insert(time: 4, dynamic: .mf)

        try map.augment(by: Number(2), entryIDs: [entryID1])

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 4])
    }

    @Test
    func augment_factorOfOne_changesNothing() throws {
        var table = DynamicMapSB()

        table.insert(time: 1, dynamic: .mp)
        table.insert(time: 3, dynamic: .f)

        let original = table

        try table.augment(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_invalidAnchorThrows() {
        var map = DynamicMapSB()

        map.insert(time: 2, dynamic: .mp)

        #expect(throws: DynamicMapSB.Error.invalidAnchor) {
            try map.augment(by: Number(2), anchor: 3)
        }
    }

    @Test
    func augment_invalidFactor() {
        var map = DynamicMapSB()

        #expect(throws: DynamicMapSB.Error.self) {
            try map.augment(by: Number(0))
        }
    }

    @Test
    func augment_nilAnchorWithEntryIDsUsesSelectedRange() throws {
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .mp)

        let entryID10 = map.insert(time: 10, dynamic: .mf).entryID
        let entryID14 = map.insert(time: 14, dynamic: .ff).entryID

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
        var map = DynamicMapSB()

        map.insert(time: 1, dynamic: .mp)
        map.insert(time: 3, dynamic: .ff)

        try map.augment(by: Number(2))

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [1, 5])
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var map = DynamicMap<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        map.insert(time: 0, dynamic: .p)
        map.insert(time: 1, dynamic: .mf)
        map.insert(time: lastTime, dynamic: .f)

        let original = map

        #expect(throws: DynamicMap<WallTime>.Error.augmentFailure(lastTime)) {
            try map.augment(by: 8)
        }

        #expect(Array(map) == Array(original))
    }

    @Test
    func augment_unknownEntryID_changesNothing() throws {
        var table = DynamicMapSB()

        table.insert(time: 1, dynamic: .mp)
        table.insert(time: 3, dynamic: .f)

        let original = table

        try table.augment(by: 2, entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_validAnchorDoesNotThrow() throws {
        var map = DynamicMapSB()

        map.insert(time: 2, dynamic: .mp)

        try map.augment(by: Number(2), anchor: 2)

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times == [2])
    }

    @Test
    func diminish_entryIDsRestrictsAffectedEntries() throws {
        var table = DynamicMapSB()

        table.insert(time: 0, dynamic: .f)

        let entryID2 = table.insert(time: 2, dynamic: .mp).entryID
        let entryID6 = table.insert(time: 6, dynamic: .f).entryID

        table.insert(time: 8, dynamic: .mp)

        try table.diminish(by: 2, entryIDs: [entryID2, entryID6])

        #expect(table.map(\.time) == [0, 2, 4, 8])
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        var table = DynamicMapSB()

        table.insert(time: 1, dynamic: .mp)
        table.insert(time: 3, dynamic: .f)

        let original = table

        try table.diminish(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func diminish_invalidFactor() {
        var map = DynamicMapSB()

        #expect(throws: DynamicMapSB.Error.self) {
            try map.diminish(by: Number(0))
        }
    }

    @Test
    func diminish_scalesTimes() throws {
        var map = DynamicMapSB()

        map.insert(time: 2, dynamic: .mp)
        map.insert(time: 6, dynamic: .ff)

        try map.diminish(by: Number(2))

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [2, 4])
    }

    @Test
    func diminish_unknownEntryID_changesNothing() throws {
        var table = DynamicMapSB()

        table.insert(time: 1, dynamic: .mp)
        table.insert(time: 3, dynamic: .f)

        let original = table

        try table.diminish(by: 2, entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func move_beforeZero_throwsAndLeavesTheTableUnchanged() {
        var table = DynamicMapSB()

        table.insert(time: 1, dynamic: .mp)
        table.insert(time: 3, dynamic: .f)

        let original = table

        #expect(throws: DynamicMapSB.Error.moveFailure(1)) {
            try table.move(by: DirectedDuration(duration: 2, direction: .backward))
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func move_entryIDsRestrictsAffectedEntries() throws {
        var map = DynamicMapSB()

        let entryID1 = map.insert(time: 0, dynamic: .mp).entryID

        map.insert(time: 4, dynamic: .mf)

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
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .mp)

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
        var map = DynamicMap<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        map.insert(time: 0, dynamic: .p)
        map.insert(time: 1, dynamic: .mf)
        map.insert(time: lastTime, dynamic: .f)

        let original = map

        #expect(throws: DynamicMap<WallTime>.Error.moveFailure(lastTime)) {
            try map.move(by: DirectedDuration(duration: WallDuration(UInt.max - 1), direction: .forward))
        }

        #expect(Array(map) == Array(original))
    }

    @Test
    func quantize_entryIDsRestrictsAffectedEntries() throws {
        var map = DynamicMapSB()

        let entryID1 = map.insert(time: 0.49, dynamic: .mp).entryID
        let entryID2 = map.insert(time: 4.49, dynamic: .mf).entryID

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
        var map = DynamicMapSB()

        map.insert(time: 0.49, dynamic: .mp)
        map.insert(time: 3.6, dynamic: .mf)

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
        var table = DynamicMapSB()

        try table.reverse(within: ScoreTime(0)...4)

        #expect(table.isEmpty)
    }

    @Test
    func reverse_entryIDsSelectionIsSelfContained() throws {
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .mp)

        let phraseID1 = map.insert(time: 10, dynamic: .mf).entryID
        let phraseID2 = map.insert(time: 12, dynamic: .ff).entryID

        map.insert(time: 20, dynamic: .p)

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
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .mp)
        map.insert(time: 2, dynamic: .ff)

        #expect(throws: DynamicMapSB.Error.invalidAnchor) {
            try map.reverse(within: ScoreTime(1)...3)
        }
    }

    @Test
    func reverse_mirrorsTimes() throws {
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .mp)
        map.insert(time: 2, dynamic: .ff)

        try map.reverse()

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 2])
    }

    @Test
    func reverse_ramp_isARampWrittenThatWay() throws {
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .pp)
        map.insert(time: 8, dynamic: .ff)

        try map.reverse()

        var written = DynamicMapSB()

        written.insert(time: 0, dynamic: .ff)
        written.insert(time: 8, dynamic: .pp)

        for step in 0...32 {
            let time = ScoreTime(Number(numerator: step, denominator: 4))

            #expect(map[time] == written[time])
        }
    }

    @Test
    func reverse_stepPairReversesWithItsSegments() throws {
        //
        // A step is two entries at the same time: the old value, then the new one
        // (the last entry at a time wins). Reversing .pp 0–4, .ff 4–8 must give
        // .ff 0–4, .pp 4–8: the pair at 4 swaps order, and both segments stay flat
        // rather than turning into glides.
        //
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .pp)
        map.insert(time: 4, dynamic: .pp)
        map.insert(time: 4, dynamic: .ff)
        map.insert(time: 8, dynamic: .ff)

        try map.reverse()

        var times: [ScoreTime] = []
        var values: [Dynamic] = []

        for entry in map {
            times.append(entry.time)
            values.append(entry.dynamic)
        }

        #expect(times == [0, 4, 4, 8])
        #expect(values == [.ff, .ff, .pp, .pp])
        #expect(map[2] == .ff)
        #expect(map[4] == .pp)
        #expect(map[6] == .pp)
    }

    @Test
    func reverse_unknownEntryID_changesNothing() throws {
        var table = DynamicMapSB()

        table.insert(time: 1, dynamic: .mp)
        table.insert(time: 3, dynamic: .f)

        let original = table

        try table.reverse(entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func reverse_validAnchorDoesNotThrow() throws {
        var map = DynamicMapSB()

        map.insert(time: 0, dynamic: .mp)
        map.insert(time: 2, dynamic: .ff)

        try map.reverse(within: ScoreTime(0)...2)

        var times: [ScoreTime] = []

        for entry in map {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 2])
    }
}
