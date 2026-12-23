// © 2025–2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct InstrumentTableTransformTests {
}

// MARK: -

extension InstrumentTableTransformTests {
    private typealias InstrumentTableSB = InstrumentTable<ScoreTime>

    @Test
    func augment_entryIDsRestrictsAffectedEntries() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")

        let entryID1 = table.insert(time: 0, instrumentID: nil).entryID

        table.insert(time: 4, instrumentID: guitar)

        try table.augment(by: Number(2), entryIDs: [entryID1])

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 4])
    }

    @Test
    func augment_factorOfOne_changesNothing() throws {
        var table = InstrumentTableSB()

        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: 3, instrumentID: instrumentID("Piano"))

        let original = table

        try table.augment(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_invalidAnchorThrows() {
        var table = InstrumentTableSB()

        table.insert(time: 2, instrumentID: nil)

        #expect(throws: InstrumentTableSB.Error.invalidAnchor) {
            try table.augment(by: Number(2), anchor: 3)
        }
    }

    @Test
    func augment_invalidFactor() {
        var table = InstrumentTableSB()

        #expect(throws: InstrumentTableSB.Error.self) {
            try table.augment(by: Number(0))
        }
    }

    @Test
    func augment_nilAnchorWithEntryIDsUsesSelectedRange() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")
        let piano = instrumentID("Piano")

        table.insert(time: 0, instrumentID: nil)

        let entryID10 = table.insert(time: 10, instrumentID: guitar).entryID
        let entryID14 = table.insert(time: 14, instrumentID: piano).entryID

        try table.augment(by: Number(2), entryIDs: [entryID10, entryID14])

        var time10: ScoreTime?
        var time14: ScoreTime?

        for entry in table {
            if entry.entryID == entryID10 {
                time10 = entry.time
            }

            if entry.entryID == entryID14 {
                time14 = entry.time
            }
        }

        //
        // Anchored to the selected entries' own low bound (10), not the whole table's
        // (0), so the selected entry at 10 stays put while the one at 14 stretches
        // relative to it:
        //
        #expect(time10 == 10)
        #expect(time14 == 18)
    }

    @Test
    func augment_scalesTimes() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")
        let piano = instrumentID("Piano")

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 3, instrumentID: piano)

        try table.augment(by: Number(2))

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times.sorted() == [1, 5])
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var table = InstrumentTable<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        table.insert(time: 0, instrumentID: nil)
        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: lastTime, instrumentID: instrumentID("Piano"))

        let original = table

        #expect(throws: InstrumentTable<WallTime>.Error.augmentFailure(lastTime)) {
            try table.augment(by: 8)
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_unknownEntryID_changesNothing() throws {
        var table = InstrumentTableSB()

        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: 3, instrumentID: instrumentID("Piano"))

        let original = table

        try table.augment(by: 2, entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_validAnchorDoesNotThrow() throws {
        var table = InstrumentTableSB()

        table.insert(time: 2, instrumentID: nil)

        try table.augment(by: Number(2), anchor: 2)

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times == [2])
    }

    @Test
    func diminish_entryIDsRestrictsAffectedEntries() throws {
        var table = InstrumentTableSB()

        table.insert(time: 0, instrumentID: instrumentID("Piano"))

        let entryID2 = table.insert(time: 2, instrumentID: instrumentID("Guitar")).entryID
        let entryID6 = table.insert(time: 6, instrumentID: instrumentID("Piano")).entryID

        table.insert(time: 8, instrumentID: instrumentID("Guitar"))

        try table.diminish(by: 2, entryIDs: [entryID2, entryID6])

        #expect(table.map(\.time) == [0, 2, 4, 8])
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        var table = InstrumentTableSB()

        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: 3, instrumentID: instrumentID("Piano"))

        let original = table

        try table.diminish(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func diminish_invalidFactor() {
        var table = InstrumentTableSB()

        #expect(throws: InstrumentTableSB.Error.self) {
            try table.diminish(by: Number(0))
        }
    }

    @Test
    func diminish_scalesTimes() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")
        let piano = instrumentID("Piano")

        table.insert(time: 2, instrumentID: guitar)
        table.insert(time: 6, instrumentID: piano)

        try table.diminish(by: Number(2))

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times.sorted() == [2, 4])
    }

    @Test
    func diminish_unknownEntryID_changesNothing() throws {
        var table = InstrumentTableSB()

        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: 3, instrumentID: instrumentID("Piano"))

        let original = table

        try table.diminish(by: 2, entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func move_beforeZero_throwsAndLeavesTheTableUnchanged() {
        var table = InstrumentTableSB()

        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: 3, instrumentID: instrumentID("Piano"))

        let original = table

        #expect(throws: InstrumentTableSB.Error.moveFailure(1)) {
            try table.move(by: DirectedDuration(duration: 2, direction: .backward))
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func move_entryIDsRestrictsAffectedEntries() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")

        let entryID1 = table.insert(time: 0, instrumentID: nil).entryID

        table.insert(time: 4, instrumentID: guitar)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try table.move(by: directedDuration, entryIDs: [entryID1])

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times.sorted() == [2, 4])
    }

    @Test
    func move_shiftsTimes() throws {
        var table = InstrumentTableSB()

        table.insert(time: 0, instrumentID: nil)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try table.move(by: directedDuration)

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times == [2])
    }

    @Test
    func move_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var table = InstrumentTable<WallTime>()
        let lastTime = WallTime(UInt.max / 4)

        table.insert(time: 0, instrumentID: nil)
        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: lastTime, instrumentID: instrumentID("Piano"))

        let original = table

        #expect(throws: InstrumentTable<WallTime>.Error.moveFailure(lastTime)) {
            try table.move(by: DirectedDuration(duration: WallDuration(UInt.max - 1), direction: .forward))
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func quantize_entryIDsRestrictsAffectedEntries() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")

        let entryID1 = table.insert(time: 0.49, instrumentID: nil).entryID
        let entryID2 = table.insert(time: 4.49, instrumentID: guitar).entryID

        let quantizer = try ScoreQuantizer(factors: [1])

        table.quantize(using: quantizer, entryIDs: [entryID1])

        var timesByID: [EntryID: ScoreTime] = [:]

        for entry in table {
            timesByID[entry.entryID] = entry.time
        }

        #expect(timesByID[entryID1] == 0)
        #expect(timesByID[entryID2] == ScoreTime(4.49))
    }

    @Test
    func quantize_snapsTimesToGrid() throws {
        var table = InstrumentTableSB()

        table.insert(time: 0.49, instrumentID: nil)

        let guitar = instrumentID("Guitar")

        table.insert(time: 3.6, instrumentID: guitar)

        let quantizer = try ScoreQuantizer(factors: [1])

        table.quantize(using: quantizer)

        var times: [ScoreTime] = []

        for entry in table {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 4])
    }

    @Test
    func reverse_empty_changesNothing() throws {
        var table = InstrumentTableSB()

        try table.reverse(within: ScoreTime(0)...4)

        #expect(table.isEmpty)
    }

    @Test
    func reverse_entryIDsSelectionIsSelfContained() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")
        let piano = instrumentID("Piano")

        table.insert(time: 0, instrumentID: nil)

        let phraseID1 = table.insert(time: 10, instrumentID: guitar).entryID
        let phraseID2 = table.insert(time: 12, instrumentID: piano).entryID

        table.insert(time: 20, instrumentID: nil)

        try table.reverse(entryIDs: [phraseID1, phraseID2])

        var phraseTimes: [ScoreTime] = []

        for entry in table {
            if entry.entryID == phraseID1 || entry.entryID == phraseID2 {
                phraseTimes.append(entry.time)
            }
        }

        //
        // Mirrored around its own bounds (10...12), not the whole table's (0...20), so
        // the phrase lands back within its own span rather than somewhere else
        // entirely. Guitar holds for all of 10...12, so it starts there; piano's stretch
        // ends where the range does, so it has no length and mirrors to 10 as well, ahead of
        // guitar:
        //
        #expect(phraseTimes == [10, 10])
        #expect(table[ScoreTime(10)] == guitar)

        var allTimes: [ScoreTime] = []

        for entry in table {
            allTimes.append(entry.time)
        }

        //
        // The entries outside the selection are untouched:
        //
        #expect(allTimes == [0, 10, 10, 20])
    }

    @Test
    func reverse_invalidAnchorThrows() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")

        table.insert(time: 0, instrumentID: nil)
        table.insert(time: 2, instrumentID: guitar)

        #expect(throws: InstrumentTableSB.Error.invalidAnchor) {
            try table.reverse(within: ScoreTime(1)...3)
        }
    }

    @Test
    func reverse_leadingStretchKeepsPrecedingUnselectedInstrument() throws {
        //
        // Flute from 0, then piccolo from 4 and oboe from 6, with only the last two reversed
        // within 2…8. The stretch 2–4 is still flute, from the unselected entry, so flute (not
        // the default) begins the stretch it mirrors to, 6–8.
        //
        var table = InstrumentTableSB()
        let flute = instrumentID("Flute")
        let oboe = instrumentID("Oboe")
        let piccolo = instrumentID("Piccolo")

        table.insert(time: 0, instrumentID: flute)

        let piccoloID = table.insert(time: 4, instrumentID: piccolo).entryID
        let oboeID = table.insert(time: 6, instrumentID: oboe).entryID

        try table.reverse(within: ScoreTime(2)...8,
                          entryIDs: [piccoloID, oboeID])

        #expect(table.map(\.time) == [0, 2, 4, 6])
        #expect(table.map(\.instrumentID) == [flute, oboe, piccolo, flute])
    }

    @Test
    func reverse_movesEachEntryToItsStretchStart() throws {
        //
        // Each entry's instrument holds until the next entry. Flute for 0–4, then piccolo for
        // 4–8, reversed within 0…8, is piccolo for 0–4, then flute for 4–8.
        //
        var table = InstrumentTableSB()
        let flute = instrumentID("Flute")
        let piccolo = instrumentID("Piccolo")

        table.insert(time: 0, instrumentID: flute)
        table.insert(time: 4, instrumentID: piccolo)

        try table.reverse(within: ScoreTime(0)...8)

        #expect(table.map(\.time) == [0, 4])
        #expect(table.map(\.instrumentID) == [piccolo, flute])
    }

    @Test
    func reverse_movesLeadingStretchToRangeEnd() throws {
        //
        // Before the first entry, the default instrument is in effect. Vanilla for 0–2, flute
        // for 2–4, then piccolo for 4–8, reversed within 0…8, is piccolo for 0–4, flute for
        // 4–6, then vanilla for 6–8. A new entry begins the vanilla stretch.
        //
        var table = InstrumentTableSB()
        let flute = instrumentID("Flute")
        let piccolo = instrumentID("Piccolo")

        table.insert(time: 2, instrumentID: flute)
        table.insert(time: 4, instrumentID: piccolo)

        try table.reverse(within: ScoreTime(0)...8)

        #expect(table.map(\.time) == [0, 4, 6])
        #expect(table.map(\.instrumentID) == [piccolo, flute, nil])
    }

    @Test
    func reverse_swapsEntriesThatShareATime() throws {
        //
        // Flute then piccolo at 4 is an instant switch: piccolo holds from 4. Reversed within
        // 0…8, piccolo holds for 0–4, and the flute stretch that had no length lands at 4,
        // ahead of oboe, which takes over from it.
        //
        var table = InstrumentTableSB()
        let flute = instrumentID("Flute")
        let oboe = instrumentID("Oboe")
        let piccolo = instrumentID("Piccolo")

        table.insert(time: 0, instrumentID: oboe)
        table.insert(time: 4, instrumentID: flute)
        table.insert(time: 4, instrumentID: piccolo)

        try table.reverse(within: ScoreTime(0)...8)

        #expect(table.map(\.time) == [0, 4, 4])
        #expect(table.map(\.instrumentID) == [piccolo, flute, oboe])
        #expect(table[ScoreTime(4)] == oboe)
    }

    @Test
    func reverse_unknownEntryID_changesNothing() throws {
        var table = InstrumentTableSB()

        table.insert(time: 1, instrumentID: instrumentID("Guitar"))
        table.insert(time: 3, instrumentID: instrumentID("Piano"))

        let original = table

        try table.reverse(entryIDs: [EntryID()])

        #expect(Array(table) == Array(original))
    }

    @Test
    func reverse_validAnchorDoesNotThrow() throws {
        var table = InstrumentTableSB()
        let guitar = instrumentID("Guitar")

        table.insert(time: 0, instrumentID: nil)
        table.insert(time: 2, instrumentID: guitar)

        try table.reverse(within: ScoreTime(0)...2)

        //
        // Vanilla holds for all of 0…2, so it starts at 0. Guitar's stretch ends where the
        // range does, so it has no length and mirrors to 0 as well, ahead of vanilla:
        //
        #expect(table.map(\.time) == [0, 0])
        #expect(table[ScoreTime(0)] == nil)
    }
}
