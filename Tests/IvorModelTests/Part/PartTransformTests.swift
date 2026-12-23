// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// swiftlint:disable file_length

struct PartTransformTests {
}

// MARK: -

extension PartTransformTests {
    @Test
    func augment_applyToExcludesAMap() throws {
        var part = PartSB(name: "Test")

        part.dynamicMap.insert(time: 0, dynamic: .mp)
        part.dynamicMap.insert(time: 2, dynamic: .ff)
        part.instrumentTable.insert(time: 0, instrumentID: nil)

        let violin = instrumentID("Violin")

        part.instrumentTable.insert(time: 2, instrumentID: violin)

        try part.augment(by: Number(2), applyTo: TransformTargets.all.subtracting(.dynamic))

        //
        // Excluded from `applyTo`, so untouched:
        //
        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes.sorted() == [0, 2])

        //
        // Included, so scaled:
        //
        var instrumentTimes: [ScoreTime] = []

        for entry in part.instrumentTable {
            instrumentTimes.append(entry.time)
        }

        #expect(instrumentTimes.sorted() == [0, 4])
    }

    @Test
    func augment_applyToExcludesMarks() throws {
        var part = markedPart()

        try part.augment(by: 2, anchor: 0, applyTo: TransformTargets.all.subtracting(.mark))

        #expect(part.markTable.map(\.time) == [1, 2])
    }

    @Test
    func augment_applyToExcludesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        try part.augment(by: Number(2), applyTo: TransformTargets.all.subtracting(.pedal))

        #expect(part.pedals[.sustain]?.map(\.time) == [0, 2])
    }

    @Test
    func augment_carriesEveryPedalTable() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        var soft = PedalTable<ScoreTime>()

        soft.insert(time: 1, level: .down)

        part.pedals[.soft] = soft

        try part.augment(by: Number(2))

        #expect(part.pedals[.sustain]?.map(\.time) == [0, 4])
        #expect(part.pedals[.soft]?.map(\.time) == [2])
    }

    @Test
    func augment_carriesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        try part.augment(by: 2)

        #expect(part.harpPedals.map(\.time) == [0, 4, 8])
        #expect(part.harpPedals.map(\.pedals) == HarpPedalFixture.tableSettings)
    }

    @Test
    func augment_carriesMufflesWithTheHarpPedals() throws {
        var part = try muffledHarpPart()

        try part.augment(by: 2)

        #expect(part.harpMuffles.map(\.time) == [2, 6])
    }

    @Test
    func augment_explicitEntryIDsBypassesPartDerivation() throws {
        var part = PartSB(name: "Test")

        let entryID1 = part.dynamicMap.insert(time: 0, dynamic: .mp).entryID

        part.dynamicMap.insert(time: 4, dynamic: .ff)

        //
        // Calling the map's own method directly, with an explicit `entryIDs`, rather than going
        // through `Part`'s `noteIDs`-driven derivation:
        //
        try part.dynamicMap.augment(by: Number(2), entryIDs: [entryID1])

        var times: [ScoreTime] = []

        for entry in part.dynamicMap {
            times.append(entry.time)
        }

        #expect(times.sorted() == [0, 4])
    }

    @Test
    func augment_mapFailureWrapsAndLeavesPartUnchanged() {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        //
        // Valid anchor for the note table's own range (5...6), but later than the
        // dynamic map's own range (0...0), so the map's own containment check fails:
        //
        #expect(throws: PartSB.Error.dynamicMapFailure(.invalidAnchor)) {
            try part.augment(by: Number(2), anchor: 5)
        }

        //
        // All-or-nothing: the note table is left exactly as it was, even though its
        // own augment would have succeeded on its own:
        //
        #expect(part.strands[0].noteTable.timeRange == ScoreTime(5)...ScoreTime(6))
    }

    @Test
    func augment_noAnchor_keepsMapAlignedWithNotes() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        let entryID = part.dynamicMap.insert(time: 2, dynamic: .ff).entryID

        try part.augment(by: Number(2))

        #expect(dynamicTime(of: entryID, in: part) == firstNoteSB(.e4, in: part)?.attack)
    }

    @Test
    func augment_noteIDsNoAnchor_keepsMapAlignedWithNotes() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        let noteID2 = part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .g4)

        let entryID = part.dynamicMap.insert(time: 2, dynamic: .ff).entryID

        try part.augment(by: Number(2), noteIDs: [noteID1, noteID2], alsoCarry: .all)

        #expect(dynamicTime(of: entryID, in: part) == firstNoteSB(.e4, in: part)?.attack)
    }

    @Test
    func augment_noteIDsRestrictsCarriedMapEntries() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 10, duration: 1, pitch: .d4)

        let entryIDEarly = part.dynamicMap.insert(time: 0, dynamic: .mp).entryID
        let entryIDLate = part.dynamicMap.insert(time: 10, dynamic: .ff).entryID

        try part.augment(by: Number(2), noteIDs: [noteID1])

        var earlyTime: ScoreTime?
        var lateTime: ScoreTime?

        for entry in part.dynamicMap {
            if entry.entryID == entryIDEarly {
                earlyTime = entry.time
            }

            if entry.entryID == entryIDLate {
                lateTime = entry.time
            }
        }

        //
        // Only the entry within note 1's own range (0...1) is carried along; the one
        // outside it is untouched, even though `applyTo` still selects the map:
        //
        #expect(earlyTime == 0)
        #expect(lateTime == 10)
    }

    @Test
    func augment_noteTableFailureWraps() {
        var part = PartSB(name: "Test")

        #expect(throws: PartSB.Error.noteTableFailure(.invalidAugmentationFactor(Number(0)))) {
            try part.augment(by: Number(0))
        }
    }

    @Test
    func augment_pedalRangeWidensDefaultAnchor() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        try part.augment(by: Number(2))

        //
        // The pedal entry at 0 is part of what's augmented, so the default anchor is 0, not the
        // note's attack at 2:
        //
        #expect(part.strands[0].noteTable.timeRange?.lowerBound == 4)
        #expect(part.pedals[.sustain]?.map(\.time) == [0, 4])
    }

    @Test
    func augment_scalesMarksAndSpans() throws {
        var part = markedPart()

        try part.augment(by: 2, anchor: 0)

        #expect(part.markTable.map(\.time) == [2, 4])
        #expect(part.markTable.first?.mark == longFermataMark(scoreDuration(1)))
    }

    @Test
    func augment_scalesNoteTableAndAllMapsByDefault() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .d4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)
        part.dynamicMap.insert(time: 2, dynamic: .ff)
        part.instrumentTable.insert(time: 0, instrumentID: nil)
        part.panMap.insert(time: 0, pan: .center)
        part.panMap.insert(time: 2, pan: .right)

        try part.augment(by: Number(2))

        #expect(part.strands[0].noteTable.timeRange?.upperBound == 6)

        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes.sorted() == [0, 4])

        var panTimes: [ScoreTime] = []

        for entry in part.panMap {
            panTimes.append(entry.time)
        }

        #expect(panTimes.sorted() == [0, 4])
    }

    @Test
    func augment_scatteredNoteIDsCoarselyDerivesEntryIDs() throws {
        var part = PartSB(name: "Test")

        //
        // A scattered, non-contiguous selection — notes at 0 and 20, skipping one at
        // 10 in between:
        //
        let noteID1 = part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 10, duration: 1, pitch: .d4)

        let noteID3 = part.strands[0].noteTable.insert(attack: 20, duration: 1, pitch: .e4)

        let entryIDLow = part.dynamicMap.insert(time: 0, dynamic: .mp).entryID
        let entryIDMiddle = part.dynamicMap.insert(time: 10, dynamic: .mf).entryID

        try part.augment(by: Number(2), noteIDs: [noteID1, noteID3], alsoCarry: .all)

        var lowTime: ScoreTime?
        var middleTime: ScoreTime?

        for entry in part.dynamicMap {
            if entry.entryID == entryIDLow {
                lowTime = entry.time
            }

            if entry.entryID == entryIDMiddle {
                middleTime = entry.time
            }
        }

        //
        // The known coarseness (§7b): the derived range is the selection's own
        // bounding box (0...21), so the untouched note's own map entry at 10 — inside
        // that box even though the note itself wasn't selected — is carried along
        // and scaled together with the selected boundary entry at 0, rather than
        // being excluded just because its own note wasn't part of the selection:
        //
        #expect(lowTime == 0)
        #expect(middleTime == 20)
    }

    @Test
    func augment_withoutTargetLeavesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        try part.augment(by: 2, applyTo: TransformTargets.all.subtracting(.harpPedal))

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 4, 8])
        #expect(part.harpPedals == HarpPedalFixture.makeTable())
    }

    @Test
    func augment_withoutTheHarpPedalTarget_leavesMuffles() throws {
        var part = try muffledHarpPart()

        try part.augment(by: 2,
                         anchor: nil,
                         selection: .whole,
                         applyTo: TransformTargets.all.subtracting(.harpPedal),
                         alsoCarry: [])

        #expect(part.harpMuffles.map(\.time) == [1, 3])
        #expect(part.harpPedals.map(\.time) == [0, 2, 4])
    }

    @Test
    func diminish_carriesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        try part.diminish(by: 2)

        #expect(part.harpPedals.map(\.time) == [0, 1, 2])
    }

    @Test
    func diminish_carriesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        try part.diminish(by: Number(2))

        #expect(part.pedals[.sustain]?.map(\.time) == [0, 1])
    }

    @Test
    func diminish_noAnchor_keepsMapAlignedWithNotes() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 3, duration: 1, pitch: .e4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        let entryID = part.dynamicMap.insert(time: 3, dynamic: .ff).entryID

        try part.diminish(by: Number(2))

        #expect(dynamicTime(of: entryID, in: part) == firstNoteSB(.e4, in: part)?.attack)
    }

    @Test
    func diminish_noteIDsNoAnchor_keepsMapAlignedWithNotes() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        let noteID2 = part.strands[0].noteTable.insert(attack: 3, duration: 1, pitch: .e4)

        part.strands[0].noteTable.insert(attack: 6, duration: 1, pitch: .g4)

        let entryID = part.dynamicMap.insert(time: 3, dynamic: .ff).entryID

        try part.diminish(by: Number(2), noteIDs: [noteID1, noteID2], alsoCarry: .all)

        #expect(dynamicTime(of: entryID, in: part) == firstNoteSB(.e4, in: part)?.attack)
    }

    @Test
    func diminish_scalesMarksAndSpans() throws {
        var part = markedPart()

        try part.diminish(by: 2, anchor: 0)

        #expect(part.markTable.map(\.time) == [scoreTime(frac(1, 2)), 1])
        #expect(part.markTable.first?.mark == longFermataMark(scoreDuration(frac(1, 4))))
    }

    @Test
    func diminish_scalesNoteTableAndDefaultMaps() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 2, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 4, duration: 2, pitch: .d4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)
        part.dynamicMap.insert(time: 4, dynamic: .ff)

        try part.diminish(by: Number(2))

        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes.sorted() == [0, 2])
    }

    @Test
    func invert_leavesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        try part.invert()

        #expect(part.harpPedals == HarpPedalFixture.makeTable())
    }

    @Test
    func invert_neverTouchesMaps() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        try part.invert()

        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes == [0])
    }

    @Test
    func invert_wholePart_mirrorsHarpMuffleStrings() throws {
        var part = try muffledHarpPart()

        try part.harpMuffles.insert(time: 4, muffle: HarpMuffle(parsing: "C4–E4"))

        //
        // Around C4…B4: D3 → A5, A3 → D5, C4 → B4, E4 → G4.
        //
        try part.invert()

        #expect(try part.harpMuffles.map(\.muffle) == [.bassWire, HarpMuffle(parsing: "D5 A5"), HarpMuffle(parsing: "G4–B4")])
    }

    @Test
    func move_applyToExcludesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try part.move(by: directedDuration, applyTo: TransformTargets.all.subtracting(.pedal))

        #expect(part.pedals[.sustain]?.map(\.time) == [0, 2])
    }

    @Test
    func move_carriesEveryStrandAndItsOwnMap() throws {
        var part = makeTwoHandPiano()

        try part.move(by: later(2))

        #expect(part.strands[0].noteTable.map(\.attack) == [2, 3].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [3].map(scoreTime))
        #expect(part.strands[1].dynamicMap?.map(\.time) == [scoreTime(3)])
    }

    @Test
    func move_carriesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        try part.move(by: later(1))

        #expect(part.harpPedals.map(\.time) == [1, 3, 5])
    }

    @Test
    func move_carriesOnlyMarksAmongSelectedNotes() throws {
        var part = markedPart()
        let selected = part.attackingIn(0...1)

        try part.move(by: later(1), noteIDs: selected, alsoCarry: .all)

        //
        // The selected notes span 0…2 (the note at 1 is a half note), so both marks move.
        //
        #expect(part.markTable.map(\.time) == [2, 3])

        var other = markedPart()

        try other.move(by: later(1), noteIDs: other.attackingIn(4...4), alsoCarry: .all)

        #expect(other.markTable.map(\.time) == [1, 2])
    }

    @Test
    func move_carriesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try part.move(by: directedDuration)

        #expect(part.pedals[.sustain]?.map(\.time) == [2, 4])
    }

    @Test
    func move_noteIDsCarriesPressEnd() throws {
        var part = PartSB(name: "Test")

        let noteID = part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 10, duration: 1, pitch: .d4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        let directedDuration = try #require(ScoreTime(0).duration(to: 4))

        try part.move(by: directedDuration, noteIDs: [noteID], alsoCarry: .all)

        //
        // The selected note spans 0...1. The pedal goes down at 0, inside it, and is still down
        // at 1, so the release at 2 moves with the selection:
        //
        #expect(part.pedals[.sustain]?.map(\.time) == [4, 6])
    }

    @Test
    func move_noteIDsLeavesNextPressWhenPedalIsUp() throws {
        var part = PartSB(name: "Test")

        let noteID = part.strands[0].noteTable.insert(attack: 0, duration: 2, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 10, duration: 1, pitch: .d4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 1, level: .up)
        sustain.insert(time: 5, level: .down)

        part.pedals[.sustain] = sustain

        let directedDuration = try #require(ScoreTime(0).duration(to: 4))

        try part.move(by: directedDuration, noteIDs: [noteID], alsoCarry: .all)

        //
        // The selected note spans 0...2, and the pedal is already up by 2, so the next press at
        // 5 stays where it is:
        //
        #expect(part.pedals[.sustain]?.map(\.time) == [4, 5, 5])
        #expect(part.pedals[.sustain]?.map(\.level) == [.down, .up, .down])
    }

    @Test
    func move_noteIDsRestrictsCarriedMapEntries() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 10, duration: 1, pitch: .d4)

        let entryIDEarly = part.dynamicMap.insert(time: 0, dynamic: .mp).entryID
        let entryIDLate = part.dynamicMap.insert(time: 10, dynamic: .ff).entryID

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try part.move(by: directedDuration, noteIDs: [noteID1], alsoCarry: .all)

        var earlyTime: ScoreTime?
        var lateTime: ScoreTime?

        for entry in part.dynamicMap {
            if entry.entryID == entryIDEarly {
                earlyTime = entry.time
            }

            if entry.entryID == entryIDLate {
                lateTime = entry.time
            }
        }

        #expect(earlyTime == 2)
        #expect(lateTime == 10)
    }

    @Test
    func move_pedalsWithoutPan() throws {
        var part = markedPart()
        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        try part.move(by: later(1), applyTo: [.pedal])

        //
        // Pedals move even when the pan map isn't a target.
        //
        #expect(part.pedals[.sustain]?.map(\.time) == [1, 3])
        #expect(part.markTable.map(\.time) == [1, 2])
    }

    @Test
    func move_selectedNotes_leavesOtherStrandsAlone() throws {
        var part = makeTwoHandPiano()
        let leftHandNote = try #require(part.strands[1].noteTable.first?.noteID)

        try part.move(by: later(1), noteIDs: [leftHandNote])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 1].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [2].map(scoreTime))
    }

    @Test
    func move_selectedNotesCarryOnlyHarpPedalsInTheirRange() throws {
        var part = HarpPedalFixture.makePart()

        //
        // The note at 2 spans 2…3, so only the entry at 2 moves.
        //
        try part.move(by: later(frac(1, 2)), noteIDs: part.attackingIn(2...2), alsoCarry: .all)

        #expect(part.harpPedals.map(\.time) == [0, scoreTime(frac(5, 2)), 4])
    }

    @Test
    func move_selectedNotesLeaveHarpPedalsWithoutAlsoCarry() throws {
        var part = HarpPedalFixture.makePart()

        try part.move(by: later(frac(1, 2)), noteIDs: part.attackingIn(2...2))

        #expect(part.harpPedals == HarpPedalFixture.makeTable())
    }

    @Test
    func move_shiftsNoteTableAndDefaultMaps() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try part.move(by: directedDuration)

        #expect(part.strands[0].noteTable.timeRange?.lowerBound == 2)

        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes == [2])
    }

    @Test
    func move_withoutTargetLeavesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        try part.move(by: later(1), applyTo: [.pedal])

        #expect(part.harpPedals == HarpPedalFixture.makeTable())
    }

    @Test
    func quantize_snapsHarpPedals() throws {
        var part = Part<ScoreTime, Pitch>(name: "Harp")
        let quantizer = try ScoreQuantizer(factors: [1])
        let time = scoreTime(frac(4, 3))

        part.harpPedals.insert(time: 0, pedals: .allNatural)
        part.harpPedals.insert(time: time, pedals: HarpPedalFixture.fSharp)
        part.quantize(using: quantizer)

        #expect(part.harpPedals.map(\.time) == [0, quantizer.quantize(time)])
    }

    @Test
    func quantize_snapsMarks() throws {
        var part = PartSB(name: "Test")
        let quantizer = try ScoreQuantizer(factors: [1])
        let time = scoreTime(frac(1, 3))

        part.markTable.insert(time: time, mark: .caesura(nil))
        part.quantize(using: quantizer)

        #expect(part.markTable.map(\.time) == [quantizer.quantize(time)])
    }

    @Test
    func quantize_toFactorsApplyToCarriesSelectedMap() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0.49, dynamic: .mp)

        try part.quantize(to: [1], applyTo: .dynamic)

        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes == [0])
    }

    @Test
    func quantize_toFactorsDefaultApplyToCarriesMaps() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0.49, dynamic: .mp)

        try part.quantize(to: [1])

        //
        // No `applyTo` given, so it defaults to `.all`, same as `augment`/`diminish`/`move`/
        // `reverse`:
        //
        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes == [0])
    }

    @Test
    func quantize_toFactorsNoteIDsRestrictsAffectedNotes() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)
        let noteID2 = part.strands[0].noteTable.insert(attack: ScoreTime(4.49), duration: 1, pitch: .d4)

        try part.quantize(to: [1], noteIDs: [noteID1])

        var attacksByID: [NoteID: ScoreTime] = [:]

        for note in part.strands[0].noteTable {
            attacksByID[note.noteID] = note.attack
        }

        #expect(attacksByID[noteID1] == 0)
        #expect(attacksByID[noteID2] == ScoreTime(4.49))
    }

    @Test
    func quantize_toFactorsNoteIDsRestrictsCarriedMapEntries() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 4, duration: 1, pitch: .d4)

        let entryIDEarly = part.dynamicMap.insert(time: 0.49, dynamic: .mp).entryID
        let entryIDLate = part.dynamicMap.insert(time: 10, dynamic: .ff).entryID

        try part.quantize(to: [1], noteIDs: [noteID1], applyTo: .dynamic, alsoCarry: .all)

        var earlyTime: ScoreTime?
        var lateTime: ScoreTime?

        for entry in part.dynamicMap {
            if entry.entryID == entryIDEarly {
                earlyTime = entry.time
            }

            if entry.entryID == entryIDLate {
                lateTime = entry.time
            }
        }

        //
        // Only the entry within note 1's own range (0.49...1.49) is carried along; the
        // one outside it is untouched, even though `applyTo` still selects the map:
        //
        #expect(earlyTime == 0)
        #expect(lateTime == 10)
    }

    @Test
    func quantize_toFactorsNoteTableFailureWraps() {
        var part = PartSB(name: "Test")

        #expect(throws: PartSB.Error.noteTableFailure(.emptyQuantizationFactors)) {
            try part.quantize(to: [])
        }
        #expect(throws: PartSB.Error.noteTableFailure(.invalidQuantizationFactor(0))) {
            try part.quantize(to: [0])
        }
    }

    @Test
    func quantize_toFactorsSnapsNoteTable() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)

        try part.quantize(to: [1])

        #expect(part.strands[0].noteTable.timeRange?.lowerBound == 0)
    }

    @Test
    func quantize_toQuantizerApplyToCarriesSelectedMap() throws {
        var part = PartSB(name: "Test")
        let quantizer = try ScoreQuantizer(factors: [1])

        part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)
        part.panMap.insert(time: 0.49, pan: .center)

        part.quantize(using: quantizer, applyTo: .pan)

        var panTimes: [ScoreTime] = []

        for entry in part.panMap {
            panTimes.append(entry.time)
        }

        #expect(panTimes == [0])
    }

    @Test
    func quantize_toQuantizerCarriesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0.9, level: .down)
        sustain.insert(time: 2.2, level: .up)

        part.pedals[.sustain] = sustain

        try part.quantize(using: ScoreQuantizer(factors: [1]))

        #expect(part.pedals[.sustain]?.map(\.time) == [1, 2])

        var excluded = PartSB(name: "Test")

        excluded.pedals[.sustain] = sustain
        try excluded.quantize(using: ScoreQuantizer(factors: [1]),
                              applyTo: TransformTargets.all.subtracting(.pedal))

        #expect(excluded.pedals[.sustain]?.map(\.time) == [0.9, 2.2])
    }

    @Test
    func quantize_toQuantizerNeverThrows() throws {
        var part = PartSB(name: "Test")
        let quantizer = try ScoreQuantizer(factors: [1])

        part.strands[0].noteTable.insert(attack: ScoreTime(0.49), duration: 1, pitch: .c4)

        part.quantize(using: quantizer)

        #expect(part.strands[0].noteTable.timeRange?.lowerBound == 0)
    }

    @Test
    func reverse_carriesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()
        var expected = HarpPedalFixture.makeTable()

        try part.reverse()
        try expected.reverse(within: 0...6)

        #expect(part.harpPedals == expected)
        #expect(part.harpPedals != HarpPedalFixture.makeTable())
    }

    @Test
    func reverse_carriesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 8, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 3, level: .up)
        sustain.insert(time: 3, level: .down)
        sustain.insert(time: 8, level: .up)

        part.pedals[.sustain] = sustain

        try part.reverse(within: ScoreTime(0)...8)

        #expect(part.pedals[.sustain]?.map(\.time) == [0, 0, 5, 5])
        #expect(part.pedals[.sustain]?.map(\.level) == [.up, .down, .up, .down])
    }

    @Test
    func reverse_keepsExactVelocitiesWithTheirNotes() throws {
        //
        // Each note's exact key velocity is a note extra, so it travels with the note. C4 (0–1,
        // velocity 100) and E4 (2–3, velocity 50), reversed within 0...3, are E4 at 0 and C4 at
        // 2, each still carrying its own velocity.
        //
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0,
                                         duration: 1,
                                         pitch: .c4,
                                         extras: Extras(elements: [Extra(name: Extra.attackVelocity.name, values: [.int(100)])]))
        part.strands[0].noteTable.insert(attack: 2,
                                         duration: 1,
                                         pitch: .e4,
                                         extras: Extras(elements: [Extra(name: Extra.attackVelocity.name, values: [.int(50)])]))
        part.dynamicMap.insert(time: 0, dynamic: .f)
        part.dynamicMap.insert(time: 2, dynamic: .p)

        try part.reverse(within: 0...3)

        let c4 = try #require(part.strands[0].noteTable.first { $0.startPitch == .c4 })
        let e4 = try #require(part.strands[0].noteTable.first { $0.startPitch == .e4 })

        #expect(c4.attack == 2)
        #expect(e4.attack == 0)
        #expect(extraValues(.attackVelocity, in: c4.extras) == [.int(100)])
        #expect(extraValues(.attackVelocity, in: e4.extras) == [.int(50)])
    }

    @Test
    func reverse_mirrorsMarks() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)
        part.markTable.insert(time: 0, mark: longFermataMark(scoreDuration(1)))
        part.markTable.insert(time: 3, mark: .caesura(nil))

        try part.reverse()

        #expect(part.markTable.map(\.time) == [1, 3])
        #expect(part.markTable.map(\.mark) == [.caesura(nil), longFermataMark(scoreDuration(1))])
    }

    @Test
    func reverse_mirrorsNoteTableAndDefaultMaps() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .d4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)
        part.dynamicMap.insert(time: 2, dynamic: .ff)

        try part.reverse()

        var dynamicTimes: [ScoreTime] = []

        for entry in part.dynamicMap {
            dynamicTimes.append(entry.time)
        }

        //
        // The notes and the map share one range, 0...3. C4 (0–1) lands at 2–3 and D4 (2–3) at
        // 0–1, so each dynamic lands on its own note's release: mp (C4's) at 3, ff (D4's) at 1.
        //
        #expect(dynamicTimes.sorted() == [1, 3])
    }

    @Test
    func reverse_noRange_keepsMapAlignedWithNotes() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        let entryID = part.dynamicMap.insert(time: 1, dynamic: .ff).entryID

        try part.reverse()

        #expect(dynamicTime(of: entryID, in: part) == firstNoteSB(.c4, in: part)?.release)
    }

    @Test
    func reverse_noteIDsNoRange_keepsMapAlignedWithNotes() throws {
        var part = PartSB(name: "Test")

        let noteID1 = part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        let noteID2 = part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .g4)

        let entryID = part.dynamicMap.insert(time: 1, dynamic: .ff).entryID

        try part.reverse(noteIDs: [noteID1, noteID2], alsoCarry: .all)

        #expect(dynamicTime(of: entryID, in: part) == firstNoteSB(.c4, in: part)?.release)
    }

    @Test
    func reverse_rangeCountsOnlyTransformedMaps() throws {
        //
        // The dynamic at 0 lies outside the notes (1–3). Left out of `applyTo`, it neither moves
        // nor widens the default range, so the notes mirror within their own 1...3.
        //
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .d4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        try part.reverse(applyTo: [])

        #expect(part.timeRange == 1...3)
        #expect(part.strands[0].noteTable.first { $0.startPitch == .d4 }?.attack == 1)
        #expect(part.dynamicMap.map(\.time) == [0])
    }

    @Test
    func transformTimeRange_includesMarks() {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.markTable.insert(time: 3, mark: longFermataMark(scoreDuration(2)))

        #expect(part.transformTimeRange(part.carryPlan(for: .whole, applyTo: .all, alsoCarry: [])) == 1...5)
        #expect(part.transformTimeRange(part.carryPlan(for: .whole, applyTo: [], alsoCarry: [])) == 1...2)
    }

    @Test
    func transpose_leavesHarpPedals() throws {
        var part = HarpPedalFixture.makePart()
        let interval = try #require(Pitch.c4.interval(to: .e4))

        try part.transpose(by: interval)

        #expect(part.harpPedals == HarpPedalFixture.makeTable())
    }

    @Test
    func transpose_neverTouchesMaps() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.instrumentTable.insert(time: 0, instrumentID: nil)

        let interval = try #require(Pitch.c4.interval(to: .e4))

        try part.transpose(by: interval)

        var instrumentTimes: [ScoreTime] = []

        for entry in part.instrumentTable {
            instrumentTimes.append(entry.time)
        }

        #expect(instrumentTimes == [0])
        #expect(part.strands[0].noteTable.pitchRange?.lowerBound == .e4)
    }

    @Test
    func transpose_neverTouchesPedals() throws {
        var part = PartSB(name: "Test")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)

        part.pedals[.sustain] = sustain

        let interval = try #require(Pitch.c4.interval(to: .e4))

        try part.transpose(by: interval)
        try part.invert()

        #expect(part.pedals[.sustain]?.map(\.time) == [0, 2])
    }

    private typealias PartSB = Part<ScoreTime, Pitch>

    @Test
    func transpose_someNotes_leavesHarpMuffleStrings() throws {
        var part = try muffledHarpPart()
        let noteID = try #require(part.strands[0].noteTable.first?.noteID)

        try part.transpose(by: #require(Pitch.c4.interval(to: .e4)), noteIDs: [noteID])

        #expect(try part.harpMuffles.map(\.muffle) == [.bassWire, HarpMuffle(parsing: "D3 A3")])
    }

    @Test
    func transpose_wholePart_movesHarpMuffleStrings() throws {
        var part = try muffledHarpPart()

        try part.harpMuffles.insert(time: 4, muffle: HarpMuffle(parsing: "A2–B2"))

        try part.transpose(by: #require(Pitch.c4.interval(to: .e4)))

        #expect(try part.harpMuffles.map(\.muffle) == [.bassWire, HarpMuffle(parsing: "F3 C4"), HarpMuffle(parsing: "C3–D3")])
        #expect(part.harpPedals == HarpPedalFixture.makeTable())
    }
}

// swiftlint:enable file_length
