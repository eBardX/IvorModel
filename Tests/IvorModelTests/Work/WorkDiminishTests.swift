// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkDiminishTests {
}

// MARK: -

extension WorkDiminishTests {
    @Test
    func diminish_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeKeyWork(makeKeyTable([(0, 2), (2, -1)]))
        var carried = work
        var left = work

        try carried.diminish(by: 2, anchor: ScoreTime.zero)
        try left.diminish(by: 2, anchor: ScoreTime.zero, applyTo: [.meter, .tempo])

        #expect(carried.scoreKeyTable?.map(\.time) == [0, 1])
        #expect(left.scoreKeyTable?.map(\.time) == [0, 2])
    }

    @Test
    func diminish_emptyWork_onlyKeys_changesNothing() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        try work.diminish(by: 2, anchor: nil as ScoreTime?, applyTo: [.key])

        #expect(work.partIDs.isEmpty)
        #expect(work.tempoMap?.isEmpty == true)
        #expect(work.meterTable?.isEmpty == true)
        #expect(work.scoreKeyTable?.isEmpty == true)
    }

    @Test
    func diminish_keepingSound_emptyTempoMap_writesTheDefaultTempoOut() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        try work.diminish(by: 2, anchor: nil as ScoreTime?, keepingSound: true)

        #expect(work.tempoMap?.map(\.scoreTime) == [0])
        #expect(work.tempoMap?.map(\.tempo) == [Tempo(60, unit: .eighth)])
    }

    @Test
    func diminish_keepingSound_preservesWallTimes() throws {
        //
        // 3/4 at ♩ = 240 diminished by 2 is 3/8 at ♪ = 240.
        //
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: .zero, tempo: Tempo(240))

        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "3/4")]),
                                     tempoMap: tempoMap,
                                     notes: [0, frac(1, 4), frac(3, 4), frac(7, 4)])
        var diminished = work

        try diminished.diminish(by: 2, anchor: nil as ScoreTime?, keepingSound: true)

        try expectSameWallTimes(diminished, work)
        #expect(diminished.meterTable?.map(\.meter) == [meter("3/8")])
        #expect(diminished.tempoMap?.first?.tempo == Tempo(240, unit: .eighth))
    }

    @Test
    func diminish_lockedWork_throwsAndLeavesWorkUnchanged() {
        var (work, partID) = makeLockedWorkSB()
        let scoreTimeRange = work.scoreTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.diminish(by: Number(2), anchor: nil as ScoreTime?, scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.diminish(by: Number(2), anchor: nil as ScoreTime?)
        }

        #expect(work.scoreTimeRange == scoreTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func diminish_mapEntryBeforeFirstNote_doesNotThrow() throws {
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

        try work.diminish(by: Number(2), anchor: nil as ScoreTime?)
    }

    @Test
    func diminish_scalesRampDuration() throws {
        //
        // `rampDuration` is in beats. Diminishing a 4-beat ramp by 2 makes it 2 beats long.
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

        try work.diminish(by: Number(2), anchor: nil as ScoreTime?)

        let entries = Array(work.tempoMap ?? TempoMap())

        #expect(entries.map(\.scoreTime) == [0, 2])

        #expect(extraValues(.rampDuration, in: entries.first?.extras) == [.double(2)])
    }

    @Test
    func diminish_wall_defaultAnchor_compressesFromTheFirstNote() throws {
        var work = makeC4WallWork([(1_000, 500), (2_000, 500)])

        try work.diminish(by: Number(2), anchor: nil as WallTime?)

        guard case let .standardWall(parts, _) = work.content.cases
        else { Issue.record("Expected standard wall-time content"); return }

        let notes = try #require(parts.first).strands[0].noteTable

        #expect(notes.map(\.attack) == [wallTime(1_000), wallTime(1_500)])
        #expect(notes.map(\.duration) == [wallDuration(250), wallDuration(250)])
    }

    @Test
    func diminish_wall_emptyWork_changesNothing() throws {
        var work = Work(content: .standardWall([], KeyTable()))

        try work.diminish(by: 2, anchor: nil as WallTime?)

        #expect(work.partIDs.isEmpty)
        #expect(work.wallKeyTable?.isEmpty == true)
    }

    @Test
    func diminish_wall_explicitAnchor_compressesFromTheAnchor() throws {
        var work = makeC4WallWork([(1_000, 500), (2_000, 500)])

        try work.diminish(by: Number(2), anchor: WallTime.zero)

        guard case let .standardWall(parts, _) = work.content.cases
        else { Issue.record("Expected standard wall-time content"); return }

        let notes = try #require(parts.first).strands[0].noteTable

        #expect(notes.map(\.attack) == [wallTime(500), wallTime(1_000)])
    }

    @Test
    func diminish_wall_lockedWork_throws() {
        var work = makeC4WallWork([(0, 500)])

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.diminish(by: Number(2), anchor: nil as WallTime?)
        }
    }

    @Test
    func diminish_wall_wrongTimeBasisThrows() {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try work.diminish(by: Number(2), anchor: nil as WallTime?)
        }
    }

    @Test
    func diminish_wallTime_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeWallKeyWork(makeWallKeyTable([(0, 2), (2_000, -1)]))
        var carried = work
        var left = work

        try carried.diminish(by: 2, anchor: WallTime.zero)
        try left.diminish(by: 2, anchor: WallTime.zero, applyTo: [.dynamic])

        #expect(carried.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(1_000)])
        #expect(left.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(2_000)])
    }

    @Test
    func diminish_withMeter_renotatesTable() throws {
        let meterTable = try makeMeterTable([(0, "6/8"), (frac(3, 2), "3/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(3, 8), 2])
        var expected = meterTable

        try expected.diminish(by: 3)
        try work.diminish(by: 3, anchor: nil as ScoreTime?)

        #expect(work.meterTable == expected)
        #expect(work.meterTable?.map(\.meter) == [meter("6/24"), meter("3/12")])
    }

    @Test
    func diminish_withoutMeter_keepsTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(3, 4)])

        try work.diminish(by: 2, anchor: nil as ScoreTime?, applyTo: [.tempo])

        #expect(work.meterTable == meterTable)
    }

    @Test
    func diminish_wrongTimeBasisThrows() {
        var work = Work(content: .standardWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.diminish(by: Number(2), anchor: nil as ScoreTime?)
        }
    }
}
