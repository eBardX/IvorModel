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

struct WorkAugmentTests {
}

// MARK: -

extension WorkAugmentTests {
    @Test
    func augment_allPartIDs_matchesWholeWork() throws {
        var violin = Part<ScoreTime, Pitch>(name: "Violin")
        var cello = Part<ScoreTime, Pitch>(name: "Cello")

        violin.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        cello.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 3, tempo: .default)

        var selected = Work(content: .standardScore([violin, cello], tempoMap, MeterTable(), KeyTable()))
        var whole = selected

        try selected.augment(by: Number(2),
                             anchor: nil as ScoreTime?,
                             scope: Work.Scope(parts: [violin.partID, cello.partID]))
        try whole.augment(by: Number(2),
                          anchor: nil as ScoreTime?)

        #expect(selected.scoreTimeRange == whole.scoreTimeRange)
        #expect(selected.tempoMap?.map(\.scoreTime) == whole.tempoMap?.map(\.scoreTime))
    }

    @Test
    func augment_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeKeyWork(makeKeyTable([(0, 2), (1, -1)]))
        var carried = work
        var left = work

        try carried.augment(by: 2, anchor: ScoreTime.zero)
        try left.augment(by: 2, anchor: ScoreTime.zero, applyTo: [.dynamic])

        #expect(carried.scoreKeyTable?.map(\.time) == [0, 2])
        #expect(left.scoreKeyTable?.map(\.time) == [0, 1])
    }

    @Test
    func augment_defaultAnchor_includesMeterEntries() throws {
        //
        // The meter starts at 0 and the only note at 1. With the meter table carried, the default
        // anchor is 0 and the rest before the note scales; without it, the anchor is the note.
        //
        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "4/4")]),
                                     notes: [1])
        var carried = work
        var notCarried = work

        try carried.augment(by: 2, anchor: nil as ScoreTime?)
        try notCarried.augment(by: 2, anchor: nil as ScoreTime?, applyTo: [])

        #expect(carried.scoreTimeRange?.lowerBound == 2)
        #expect(notCarried.scoreTimeRange?.lowerBound == 1)
    }

    @Test
    func augment_defaultAnchorIncludesKeyEntries() throws {
        var part = Part<ScoreTime, Pitch>(name: "Piano")

        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .c4)

        var work = try Work(content: .standardScore([part], TempoMap(), MeterTable(), makeKeyTable([(1, 2)])))

        try work.augment(by: 2, anchor: nil as ScoreTime?)

        // The anchor resolves to the key entry at 1, before the first note.
        #expect(work.scoreKeyTable?.map(\.time) == [1])
        #expect(work.scoreTimeRange?.lowerBound == 3)
    }

    @Test
    func augment_emptyWork_onlyKeys_changesNothing() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        try work.augment(by: 2, anchor: nil as ScoreTime?, applyTo: [.key])

        #expect(work.partIDs.isEmpty)
        #expect(work.tempoMap?.isEmpty == true)
        #expect(work.meterTable?.isEmpty == true)
        #expect(work.scoreKeyTable?.isEmpty == true)
    }

    @Test
    func augment_failureWrapsAsHarpPedalTableTransformFailure() {
        var part = Part<ScoreTime, Pitch>(name: "Harp")

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .c4)
        part.harpPedals.insert(time: 0, pedals: .allNatural)

        let partID = part.partID
        let detail = HarpPedalTable<ScoreTime>.Error.invalidAnchor.message
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.harpPedalTableTransformFailure(kind: .augment,
                                                                  partID: partID,
                                                                  detail: detail)) {
            try work.augment(by: Number(2), anchor: ScoreTime(5))
        }
    }

    @Test
    func augment_keepingSound_emptyTempoMap_writesTheDefaultTempoOut() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        try work.augment(by: 2, anchor: nil as ScoreTime?, keepingSound: true)

        #expect(work.tempoMap?.map(\.scoreTime) == [0])
        #expect(work.tempoMap?.map(\.tempo) == [Tempo(60, unit: .half)])
    }

    @Test
    func augment_keepingSound_preservesWallTimes() throws {
        //
        // 3/8 at ♪ = 240 augmented by 2 is 3/4 at ♩ = 240, and sounds the same, ramp and all.
        //
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: .zero, tempo: Tempo(240, unit: .eighth))
        tempoMap.insert(scoreTime: scoreTime(frac(3, 2)), tempo: Tempo(180, unit: .eighth))

        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "3/8")]),
                                     tempoMap: tempoMap,
                                     notes: [0, frac(1, 8), frac(3, 8), frac(3, 4), frac(9, 8), 2])
        var augmented = work

        try augmented.augment(by: 2, anchor: nil as ScoreTime?, keepingSound: true)

        try expectSameWallTimes(augmented, work)
        #expect(augmented.meterTable?.map(\.meter) == [meter("3/4")])
        #expect(augmented.tempoMap?.first?.tempo == Tempo(240, unit: .quarter))
    }

    @Test
    func augment_keepingSound_withoutTempo_doesNothing() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: .zero, tempo: Tempo(240, unit: .eighth))

        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "3/8")]),
                                     tempoMap: tempoMap,
                                     notes: [0, frac(3, 8)])
        let applyTo = TransformTargets.all.subtracting(.tempo)
        var keeping = work
        var plain = work

        try keeping.augment(by: 2, anchor: nil as ScoreTime?, applyTo: applyTo, keepingSound: true)
        try plain.augment(by: 2, anchor: nil as ScoreTime?, applyTo: applyTo)

        #expect(keeping.tempoMap == work.tempoMap)
        #expect(keeping.tempoMap == plain.tempoMap)
        #expect(keeping.meterTable == plain.meterTable)
        #expect(keeping.scoreTimeRange == plain.scoreTimeRange)
    }

    @Test
    func augment_leadingRestScales() throws {
        //
        // The tempo and dynamic are set at 0 and the first note attacks at 1. The default anchor
        // covers every layer that moves, so it's 0, and the beat of rest scales with the notes.
        //
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0, dynamic: .mf)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?)

        let augmented = try #require(work.part(part.partID, as: Part<ScoreTime, Pitch>.self))

        #expect(augmented.strands[0].noteTable.map(\.attack) == [2])
        #expect(augmented.dynamicMap.map(\.time) == [0])
        #expect(work.tempoMap?.map(\.scoreTime) == [0])
    }

    @Test
    func augment_lockedWork_throwsAndLeavesWorkUnchanged() {
        var (work, partID) = makeLockedWorkSB()
        let scoreTimeRange = work.scoreTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.augment(by: Number(2), anchor: nil as ScoreTime?, scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.augment(by: Number(2), anchor: nil as ScoreTime?)
        }

        #expect(work.scoreTimeRange == scoreTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func augment_mapEntryBeforeFirstNote_doesNotThrow() throws {
        //
        // The work opens with a beat of rest: the tempo and the part's dynamic are set at 0,
        // the first note attacks at 1. With no explicit anchor, the work resolves one from the
        // notes alone (1), which every map then rejects as later than its own first entry (0).
        //
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        part.dynamicMap.insert(time: 0, dynamic: .mf)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?)
    }

    @Test
    func augment_noteScope_anchorsAtTheFirstChosenNote() throws {
        var work = ScopeFixture.work()
        let piano = ScopeFixture.piano(work)
        let secondNote = try #require(piano.strands[0].noteTable.last?.noteID)

        try work.augment(by: 2, anchor: nil as ScoreTime?, scope: Work.Scope(notes: [secondNote]))

        let note = try #require(ScopeFixture.piano(work).strands[0].noteTable.last)

        #expect(note.attack == scoreTime(1))
        #expect(note.duration == scoreDuration(2))
    }

    @Test
    func augment_onePartOfTwo_withoutMeter_keepsTable() throws {
        var violin = Part<ScoreTime, Pitch>(name: "Violin")
        var cello = Part<ScoreTime, Pitch>(name: "Cello")

        violin.strands[0].noteTable.insert(attack: 0, duration: .quarter, pitch: .c4)
        cello.strands[0].noteTable.insert(attack: 0, duration: .quarter, pitch: .c3)

        let meterTable = try makeMeterTable([(0, "3/4"), (frac(3, 2), "2/4")])
        var work = Work(content: .standardScore([violin, cello], TempoMap(), meterTable, KeyTable()))

        try work.augment(by: 2,
                         anchor: nil as ScoreTime?,
                         applyTo: TransformTargets.all.subtracting([.tempo, .meter]),
                         scope: Work.Scope(parts: [violin.partID]))

        #expect(work.meterTable == meterTable)
        #expect(work.part(violin.partID, as: Part<ScoreTime, Pitch>.self)?.strands[0].noteTable.first?.duration == .half)
    }

    @Test
    func augment_partIDs_allOrNothingLeavesWorkUnchangedOnFailure() {
        var goodPart = Part<ScoreTime, Pitch>(name: "Violin")
        var badPart = Part<ScoreTime, Pitch>(name: "Cello")

        goodPart.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        badPart.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .e4)

        let partIDs: Set<PartID> = [goodPart.partID, badPart.partID]
        var work = Work(content: .standardScore([goodPart, badPart], TempoMap(), MeterTable(), KeyTable()))

        //
        // An explicit anchor of 3 is later than `goodPart`'s own range (0...1), so its
        // containment check fails, even though it's a valid anchor for `badPart` (5...6):
        //
        #expect(throws: Work.Error.self) {
            try work.augment(by: Number(2), anchor: ScoreTime(3), scope: Work.Scope(parts: partIDs))
        }

        #expect(work.partName(at: 0) == "Violin")
        #expect(work.scoreTimeRange == ScoreTime(0)...ScoreTime(6))
    }

    @Test
    func augment_scalesRampDuration() throws {
        //
        // `rampDuration` is in beats. Augmenting a 4-beat ramp by 2 makes it 8 beats long.
        //
        let t60 = Tempo(60)
        let t120 = Tempo(120)
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0,
                        tempo: t60,
                        extras: Extras(elements: [Extra(name: Extra.rampStartTempo.name, values: [.double(60)]),
                                                  Extra(name: Extra.rampEndTempo.name, values: [.double(120)]),
                                                  Extra(name: Extra.rampDuration.name, values: [.double(4)])]))
        tempoMap.insert(scoreTime: 4, tempo: t120)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?)

        let entries = Array(work.tempoMap ?? TempoMap())

        #expect(entries.map(\.scoreTime) == [0, 8])

        #expect(extraValues(.rampDuration, in: entries.first?.extras) == [.double(8)])
    }

    @Test
    func augment_singlePart_scalesOnlyThatPart() throws {
        var part1 = Part<ScoreTime, Pitch>(name: "Violin")
        var part2 = Part<ScoreTime, Pitch>(name: "Cello")

        part1.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part2.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .e4)

        let targetID = part1.partID
        var work = Work(content: .standardScore([part1, part2], TempoMap(), MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?, scope: Work.Scope(parts: [targetID]))

        #expect(work.partName(at: 0) == "Violin")
        #expect(work.partName(at: 1) == "Cello")
    }

    @Test
    func augment_unknownPartID_throws() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let unknownID = PartID()

        #expect(throws: Work.Error.unknownPartID(unknownID)) {
            try work.augment(by: Number(2), anchor: nil as ScoreTime?, scope: Work.Scope(parts: [unknownID]))
        }
        #expect(work.partCount == 1)
    }

    @Test
    func augment_wall_defaultAnchor_stretchesFromTheFirstNote() throws {
        var work = makeC4WallWork([(1_000, 500), (2_000, 500)])

        try work.augment(by: Number(2), anchor: nil as WallTime?)

        guard case let .standardWall(parts, _) = work.content.cases
        else { Issue.record("Expected standard wall-time content"); return }

        let notes = try #require(parts.first).strands[0].noteTable

        #expect(notes.map(\.attack) == [wallTime(1_000), wallTime(3_000)])
        #expect(notes.map(\.duration) == [wallDuration(1_000), wallDuration(1_000)])
    }

    @Test
    func augment_wall_emptyWork_changesNothing() throws {
        var work = Work(content: .standardWall([], KeyTable()))

        try work.augment(by: 2, anchor: nil as WallTime?)

        #expect(work.partIDs.isEmpty)
        #expect(work.wallKeyTable?.isEmpty == true)
    }

    @Test
    func augment_wall_explicitAnchor_stretchesFromTheAnchor() throws {
        var work = makeC4WallWork([(1_000, 500), (2_000, 500)])

        try work.augment(by: Number(2), anchor: WallTime.zero)

        guard case let .standardWall(parts, _) = work.content.cases
        else { Issue.record("Expected standard wall-time content"); return }

        let notes = try #require(parts.first).strands[0].noteTable

        #expect(notes.map(\.attack) == [wallTime(2_000), wallTime(4_000)])
    }

    @Test
    func augment_wall_lockedWork_throws() {
        var work = makeC4WallWork([(0, 500)])

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.augment(by: Number(2), anchor: nil as WallTime?)
        }
    }

    @Test
    func augment_wall_wrongTimeBasisThrows() {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try work.augment(by: Number(2), anchor: nil as WallTime?)
        }
    }

    @Test
    func augment_wallTime_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeWallKeyWork(makeWallKeyTable([(0, 2), (1_000, -1)]))
        var carried = work
        var left = work

        try carried.augment(by: 2, anchor: WallTime.zero)
        try left.augment(by: 2, anchor: WallTime.zero, applyTo: [.dynamic])

        #expect(carried.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(2_000)])
        #expect(left.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(1_000)])
    }

    @Test
    func augment_wallTime_defaultAnchorIncludesKeys() throws {
        //
        // The notes start at 1 s, the first key at 0.5 s: with keys carried, the anchor is 0.5 s.
        //
        var part = Part<WallTime, Pitch>(name: "Piano")

        part.strands[0].noteTable.insert(attack: wallTime(1_000), duration: wallDuration(1_000), pitch: .c4)

        var work = try Work(content: .standardWall([part], makeWallKeyTable([(500, 2)])))

        try work.augment(by: 2)

        #expect(work.wallKeyTable?.map(\.time) == [wallTime(500)])
        #expect(try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self)).strands[0].noteTable.map(\.attack) == [wallTime(1_500)])
    }

    @Test
    func augment_wholeWorkScore_applyToAll_scalesEveryLayerConsistently() throws {
        var part1 = Part<ScoreTime, Pitch>(name: "Violin")
        var part2 = Part<ScoreTime, Pitch>(name: "Cello")

        part1.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part1.dynamicMap.insert(time: 0, dynamic: .mp)
        part1.instrumentTable.insert(time: 0, instrumentID: nil)
        part1.panMap.insert(time: 0, pan: .center)

        part2.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        part2.dynamicMap.insert(time: 2, dynamic: .mf)
        part2.instrumentTable.insert(time: 2, instrumentID: nil)
        part2.panMap.insert(time: 2, pan: .left)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([part1, part2], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?, applyTo: .all)

        //
        // Every part's note table, dynamic map, instrument table, and pan map, and the work's
        // tempo map, all scaled consistently relative to the same anchor (the aggregate
        // score-time range's lower bound, 0).
        //
        guard case let .standardScore(parts, newTempoMap, _, _) = work.content.cases
        else { Issue.record("Expected .standardScore content."); return }

        #expect(parts.count == 2)

        var attacksAndDurations: [(ScoreTime, ScoreTime.DurationType)] = []
        var dynamicTimes: [ScoreTime] = []
        var instrumentTimes: [ScoreTime] = []
        var panTimes: [ScoreTime] = []

        for part in parts {
            for note in part.strands[0].noteTable {
                attacksAndDurations.append((note.attack, note.duration))
            }

            for entry in part.dynamicMap {
                dynamicTimes.append(entry.time)
            }

            for entry in part.instrumentTable {
                instrumentTimes.append(entry.time)
            }

            for entry in part.panMap {
                panTimes.append(entry.time)
            }
        }

        var tempoTimes: [ScoreTime] = []

        for entry in newTempoMap {
            tempoTimes.append(entry.scoreTime)
        }

        #expect(attacksAndDurations.map(\.0).sorted() == [0, 4])
        #expect(attacksAndDurations.map(\.1).sorted() == [2, 2])
        #expect(dynamicTimes.sorted() == [0, 4])
        #expect(instrumentTimes.sorted() == [0, 4])
        #expect(panTimes.sorted() == [0, 4])
        #expect(tempoTimes.sorted() == [0, 4])
    }

    @Test
    func augment_wholeWorkScore_applyToEmpty_leavesTempoMapUntouched() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?, applyTo: [])

        let tempoTimes = work.tempoMap?.map(\.scoreTime) ?? []

        #expect(tempoTimes.sorted() == [0, 2])
    }

    @Test
    func augment_wholeWorkScore_applyToWithoutTempo_leavesTempoMapUntouched() throws {
        //
        // Only `.tempo` carries the tempo map, however many other maps `applyTo` names. Its
        // entries then don't widen the default anchor either: the notes start at 1, so they
        // scale from there.
        //
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2),
                         anchor: nil as ScoreTime?,
                         applyTo: [.dynamic, .instrument, .pan])

        let augmented = try #require(work.part(part.partID, as: Part<ScoreTime, Pitch>.self))

        #expect(work.tempoMap?.map(\.scoreTime) == [0, 2])
        #expect(augmented.strands[0].noteTable.map(\.attack) == [1])
        #expect(augmented.timeRange == 1...3)
    }

    @Test
    func augment_wholeWorkScore_scalesEveryPartAndTempoMap() throws {
        var part1 = Part<ScoreTime, Pitch>(name: "Violin")
        var part2 = Part<ScoreTime, Pitch>(name: "Cello")

        part1.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part2.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([part1, part2], tempoMap, MeterTable(), KeyTable()))

        try work.augment(by: Number(2), anchor: nil as ScoreTime?)

        #expect(work.scoreTimeRange?.upperBound == 6)

        let tempoTimes = work.tempoMap?.map(\.scoreTime) ?? []

        #expect(tempoTimes.sorted() == [0, 4])
    }

    @Test
    func augment_wholeWorkScore_wrongTimeBasisThrows() {
        var work = Work(content: .standardWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.augment(by: Number(2), anchor: nil as ScoreTime?)
        }
    }

    @Test
    func augment_withMeter_invalidFactor_throwsMeterTableTransformFailure() throws {
        var work = try makeMeterWork(meterTable: makeMeterTable([(0, "3/4")]),
                                     notes: [])

        #expect(throws: Work.Error.meterTableTransformFailure(kind: .augment,
                                                              detail: MeterTable.Error.invalidAugmentationFactor(frac(1, 2)).message)) {
            try work.augment(by: frac(1, 2), anchor: nil as ScoreTime?, applyTo: [.meter], alsoCarry: [.meter], scope: Work.Scope(parts: []))
        }
    }

    @Test
    func augment_withMeter_renotatesTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4"), (frac(3, 2), "2+2+3/8")],
                                            pickup: frac(1, 4))
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(1, 4), 1, 2])
        var expected = meterTable

        try expected.augment(by: frac(3, 2))
        try work.augment(by: frac(3, 2), anchor: nil as ScoreTime?)

        #expect(work.meterTable == expected)
        #expect(work.meterTable?.map(\.meter) == [meter("9/8"), meter("6+6+9/16")])
        #expect(work.meterTable?.pickup == scoreDuration(frac(3, 8)))
    }

    @Test
    func augment_withoutMeter_keepsTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(3, 4)])

        try work.augment(by: 2, anchor: nil as ScoreTime?, applyTo: TransformTargets.all.subtracting(.meter))

        #expect(work.meterTable == meterTable)
        #expect(work.scoreTimeRange?.lowerBound == .zero)
        #expect(work.scoreTimeRange?.upperBound == scoreTime(frac(7, 4)))
    }

    @Test
    func mapTransformFailure_wrapsUnderlyingDynamicMapError() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0, dynamic: .mp)

        let partID = part.partID
        let detail = "Invalid anchor: does not contain the range of entries it is being applied to"
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.dynamicMapTransformFailure(kind: .augment,
                                                              partID: partID,
                                                              detail: detail)) {
            try work.augment(by: Number(2), anchor: ScoreTime(5))
        }

        #expect(work.scoreTimeRange == ScoreTime(5)...ScoreTime(6))
    }

    @Test
    func mapTransformFailure_wrapsUnderlyingInstrumentTableError() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .c4)
        part.instrumentTable.insert(time: 0, instrumentID: nil)

        let partID = part.partID
        let detail = "Invalid anchor: does not contain the range of entries it is being applied to"
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.instrumentTableTransformFailure(kind: .augment,
                                                                   partID: partID,
                                                                   detail: detail)) {
            try work.augment(by: Number(2), anchor: ScoreTime(5))
        }

        #expect(work.scoreTimeRange == ScoreTime(5)...ScoreTime(6))
    }

    @Test
    func mapTransformFailure_wrapsUnderlyingPanMapError() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .c4)
        part.panMap.insert(time: 0, pan: .center)

        let partID = part.partID
        let detail = "Invalid anchor: does not contain the range of entries it is being applied to"
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.panMapTransformFailure(kind: .augment,
                                                          partID: partID,
                                                          detail: detail)) {
            try work.augment(by: Number(2), anchor: ScoreTime(5))
        }

        #expect(work.scoreTimeRange == ScoreTime(5)...ScoreTime(6))
    }
}

// swiftlint:enable file_length
