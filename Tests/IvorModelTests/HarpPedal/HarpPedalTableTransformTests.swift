// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct HarpPedalTableTransformTests {
}

// MARK: -

extension HarpPedalTableTransformTests {
    private typealias TableSB = HarpPedalTable<ScoreTime>

    @Test
    func augment_anchor() throws {
        var table = HarpPedalFixture.makeTable()

        try table.augment(by: Number(2), anchor: 0)

        #expect(table.map(\.time) == [0, 4, 8])
    }

    @Test
    func augment_entryIDsRestrictsAffectedEntries() throws {
        var table = HarpPedalFixture.makeTable()

        let entryIDs = table.map(\.entryID)

        try table.augment(by: Number(2), entryIDs: [entryIDs[1], entryIDs[2]])

        //
        // Anchored to the selected entries' own low bound (2), so 2 stays and 4 goes to 6:
        //
        #expect(table.map(\.time) == [0, 2, 6])
        #expect(table.map(\.entryID) == entryIDs)
    }

    @Test
    func augment_invalidAnchorThrows() {
        var table = HarpPedalFixture.makeTable()

        #expect(throws: TableSB.Error.invalidAnchor) {
            try table.augment(by: Number(2), anchor: 1)
        }
    }

    @Test
    func augment_invalidFactor() {
        var table = HarpPedalFixture.makeTable()

        #expect(throws: TableSB.Error.invalidAugmentationFactor(Number(0))) {
            try table.augment(by: Number(0))
        }
    }

    @Test
    func augment_keepsSettingsAndIdentities() throws {
        var table = HarpPedalFixture.makeTable()

        let original = Array(table)

        try table.augment(by: Number(3))

        #expect(table.map(\.time) == [0, 6, 12])
        #expect(table.map(\.pedals) == original.map(\.pedals))
        #expect(table.map(\.entryID) == original.map(\.entryID))
    }

    @Test
    func augment_landingOnUnselectedKeepsLater() throws {
        var table = TableSB()

        let selected = table.insert(time: 1, pedals: .allNatural).entryID

        table.insert(time: 2, pedals: HarpPedalFixture.fSharp)

        let third = table.insert(time: 3, pedals: HarpPedalFixture.bFlat).entryID

        try table.augment(by: Number(2), anchor: 0, entryIDs: [selected])

        //
        // The selected entry goes from 1 to 2, onto the F♯ entry, which is later in table
        // order and wins.
        //
        #expect(table.map(\.time) == [2, 3])
        #expect(table.map(\.pedals) == [HarpPedalFixture.fSharp, HarpPedalFixture.bFlat])
        #expect(table.last?.entryID == third)
    }

    @Test
    func diminish_invalidFactor() {
        var table = HarpPedalFixture.makeTable()

        #expect(throws: TableSB.Error.invalidDiminutionFactor(Number(0))) {
            try table.diminish(by: Number(0))
        }
    }

    @Test
    func diminish_landingOnUnselectedKeepsLater() throws {
        var table = TableSB()

        table.insert(time: 2, pedals: .allNatural)

        let selected = table.insert(time: 4, pedals: HarpPedalFixture.fSharp).entryID

        try table.diminish(by: Number(2), anchor: 0, entryIDs: [selected])

        //
        // The selected entry comes from 4 to 2, onto the unselected one before it. It's later
        // in table order, so its setting is the one in force from 2 on.
        //
        #expect(table.map(\.time) == [2])
        #expect(table.first?.entryID == selected)
    }

    @Test
    func diminish_scalesTimes() throws {
        var table = HarpPedalFixture.makeTable()

        try table.diminish(by: Number(2))

        #expect(table.map(\.time) == [0, 1, 2])
    }

    @Test
    func move_beforeZero_throwsAndLeavesTheTableUnchanged() {
        let original = HarpPedalFixture.makeTable()
        var table = original

        #expect(throws: TableSB.Error.moveFailure(0)) {
            try table.move(by: DirectedDuration(duration: 1, direction: .backward))
        }

        #expect(table == original)
    }

    @Test
    func move_entryIDsRestrictsAffectedEntries() throws {
        var table = HarpPedalFixture.makeTable()

        let entryIDs = table.map(\.entryID)
        let directedDuration = try #require(ScoreTime(0).duration(to: 3))

        try table.move(by: directedDuration, entryIDs: [entryIDs[1]])

        #expect(table.map(\.time) == [0, 4, 5])
        #expect(table.map(\.entryID) == [entryIDs[0], entryIDs[2], entryIDs[1]])
    }

    @Test
    func move_onToUnselectedKeepsLater() throws {
        var table = HarpPedalFixture.makeTable()

        let entryIDs = table.map(\.entryID)
        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try table.move(by: directedDuration, entryIDs: [entryIDs[1]])

        //
        // The F♯ entry moves from 2 to 4, onto the B♭ entry, which is later in table order.
        //
        #expect(table.map(\.time) == [0, 4])
        #expect(table.map(\.entryID) == [entryIDs[0], entryIDs[2]])
    }

    @Test
    func move_shiftsTimes() throws {
        var table = HarpPedalFixture.makeTable()

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try table.move(by: directedDuration)

        #expect(table.map(\.time) == [2, 4, 6])
    }

    @Test
    func quantize_entryIDsRestrictsAffectedEntries() throws {
        var table = TableSB()

        let entryID1 = table.insert(time: 0.49, pedals: .allNatural).entryID
        let entryID2 = table.insert(time: 4.49, pedals: HarpPedalFixture.fSharp).entryID

        try table.quantize(using: ScoreQuantizer(factors: [1]), entryIDs: [entryID1])

        #expect(table.map(\.time) == [0, ScoreTime(4.49)])
        #expect(table.map(\.entryID) == [entryID1, entryID2])
    }

    @Test
    func quantize_mergedEntriesKeepLater() throws {
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural)
        table.insert(time: 1.9, pedals: HarpPedalFixture.fSharp)

        let later = table.insert(time: 2.1, pedals: HarpPedalFixture.bFlat).entryID

        try table.quantize(using: ScoreQuantizer(factors: [1]))

        //
        // 1.9 and 2.1 both snap to 2: one entry per time, and the later one's setting, in force
        // after 2.1, wins.
        //
        #expect(table.map(\.time) == [0, 2])
        #expect(table.last?.entryID == later)
        #expect(table[ScoreTime(2)] == HarpPedalFixture.bFlat)
    }

    @Test
    func quantize_snapsTimesToGrid() throws {
        var table = TableSB()

        table.insert(time: 0.49, pedals: .allNatural)
        table.insert(time: 3.6, pedals: HarpPedalFixture.fSharp)

        try table.quantize(using: ScoreQuantizer(factors: [1]))

        #expect(table.map(\.time) == [0, 4])
    }

    @Test
    func reverse_documentationExample() throws {
        //
        // PedalTable's example, with settings for levels: one setting at 0 and another at 4,
        // reversed within 0…8, gives the second at 0 and the first at 4.
        //
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural)
        table.insert(time: 4, pedals: HarpPedalFixture.fSharp)

        try table.reverse(within: ScoreTime(0)...8)

        #expect(table.map(\.time) == [0, 4])
        #expect(table.map(\.pedals) == [HarpPedalFixture.fSharp, .allNatural])
    }

    @Test
    func reverse_entryIDsSelectionIsSelfContained() throws {
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural)

        let phraseID1 = table.insert(time: 10, pedals: HarpPedalFixture.fSharp).entryID
        let phraseID2 = table.insert(time: 12, pedals: HarpPedalFixture.bFlat).entryID

        table.insert(time: 20, pedals: .allNatural)

        try table.reverse(entryIDs: [phraseID1, phraseID2])

        //
        // Mirrored around its own bounds (10…12). F♯ holds for all of 10…12, so it starts there.
        // B♭'s stretch ends where the range does, so it has no length and mirrors to 10 as
        // well, where F♯, holding longer, wins.
        //
        #expect(table.map(\.time) == [0, 10, 20])
        #expect(table[ScoreTime(10)] == HarpPedalFixture.fSharp)
        #expect(table.map(\.entryID).contains(phraseID1))
    }

    @Test
    func reverse_invalidAnchorThrows() {
        var table = HarpPedalFixture.makeTable()

        #expect(throws: TableSB.Error.invalidAnchor) {
            try table.reverse(within: ScoreTime(1)...8)
        }
    }

    @Test
    func reverse_leadingStretchKeepsPrecedingSetting() throws {
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural)

        let first = table.insert(time: 2, pedals: HarpPedalFixture.fSharp).entryID
        let second = table.insert(time: 4, pedals: HarpPedalFixture.bFlat).entryID

        try table.reverse(within: ScoreTime(1)...8, entryIDs: [first, second])

        //
        // Within 1…8: B♭ (4…8) mirrors to 1…5, F♯ (2…4) to 5…7, and the stretch before F♯
        // (1…2, all natural) to 7…8, where a new entry begins it.
        //
        #expect(table.map(\.time) == [0, 1, 5, 7])
        #expect(table.map(\.pedals) == [.allNatural, HarpPedalFixture.bFlat, HarpPedalFixture.fSharp, .allNatural])
    }

    @Test
    func reverse_leadingStretchUnpedaled() throws {
        var table = TableSB()

        table.insert(time: 2, pedals: .allNatural)
        table.insert(time: 4, pedals: HarpPedalFixture.fSharp)

        try table.reverse(within: ScoreTime(0)...8)

        //
        // F♯ (4…8) mirrors to 0…4 and all natural (2…4) to 4…6. Before 2 the part wasn't
        // pedaled, so nothing begins 6…8, and all natural runs on.
        //
        #expect(table.map(\.time) == [0, 4])
        #expect(table.map(\.pedals) == [HarpPedalFixture.fSharp, .allNatural])
    }

    @Test
    func reverse_unknownEntryID_changesNothing() throws {
        let original = HarpPedalFixture.makeTable()
        var table = original

        try table.reverse(entryIDs: [EntryID()])

        #expect(table == original)
    }

    @Test
    func reverse_zeroLengthStretchesKeepOneEntryPerTime() throws {
        var table = TableSB()

        table.insert(time: 0, pedals: .allNatural)
        table.insert(time: 2, pedals: HarpPedalFixture.fSharp)

        try table.reverse(within: ScoreTime(0)...2)

        //
        // All natural holds for all of 0…2, so it starts at 0. F♯'s stretch ends where the
        // range does, so it has no length and mirrors to 0 as well, where all natural wins.
        //
        #expect(table.map(\.time) == [0])
        #expect(table[ScoreTime(0)] == .allNatural)
    }
}
