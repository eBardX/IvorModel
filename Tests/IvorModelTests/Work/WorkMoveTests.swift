// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkMoveTests {
}

// MARK: -

extension WorkMoveTests {
    @Test
    func move_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeKeyWork(makeKeyTable([(0, 2), (2, -1)]))
        let later = DirectedDuration(duration: beats(1), direction: .forward)
        var carried = work
        var left = work

        try carried.move(by: later)
        try left.move(by: later, applyTo: TransformTargets.all.subtracting(.key))

        #expect(carried.beatKeyTable?.map(\.time) == [1, 3])
        #expect(left.beatKeyTable?.map(\.time) == [0, 2])
    }

    @Test
    func move_lockedWork_throwsAndLeavesWorkUnchanged() throws {
        var (work, partID) = makeLockedWorkSB()
        let directedDuration = try #require(BeatTime(0).duration(to: 2))
        let beatTimeRange = work.beatTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.move(by: directedDuration, scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.move(by: directedDuration)
        }

        #expect(work.beatTimeRange == beatTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func move_wallTime_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeWallKeyWork(makeWallKeyTable([(0, 2), (2_000, -1)]))
        let later = DirectedDuration(duration: wallDuration(1_000), direction: .forward)
        var carried = work
        var left = work

        try carried.move(by: later)
        try left.move(by: later, applyTo: TransformTargets.all.subtracting(.key))

        #expect(carried.wallKeyTable?.map(\.time) == [wallTime(1_000), wallTime(3_000)])
        #expect(left.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(2_000)])
    }

    @Test
    func move_wallTime_partOfTheWorkLeavesKeys() throws {
        var work = try makeWallKeyWork(makeWallKeyTable([(0, 2), (2_000, -1)]))
        let noteID = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self)?.strands[0].noteTable.notes.first).noteID

        try work.move(by: DirectedDuration(duration: wallDuration(1_000), direction: .forward),
                      scope: Work.Scope(notes: [noteID]))

        #expect(work.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(2_000)])
    }

    @Test
    func move_wholeWorkBeat_shiftsEveryPartAndTempoMap() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: 0, tempo: .default)

        var work = Work(content: .standardBeat([part], tempoMap, MeterTable(), KeyTable()))

        let directedDuration = try #require(BeatTime(0).duration(to: 2))

        try work.move(by: directedDuration)

        #expect(work.beatTimeRange?.lowerBound == 2)

        let tempoTimes = work.tempoMap?.map(\.beatTime) ?? []

        #expect(tempoTimes == [2])
    }

    @Test
    func move_withMeter_movesTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4"), (frac(3, 2), "2/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(3, 4)])
        let shift = DirectedDuration(duration: BeatDuration.quarter, direction: .forward)
        var expected = meterTable

        expected.move(by: shift)

        try work.move(by: shift)

        #expect(work.meterTable == expected)
        #expect(work.meterTable?.first?.beatTime == .zero)
        #expect(work.meterTable?.pickup == .quarter)
        #expect(work.meterTable?.position(at: beatTime(frac(1, 4)))?.bar == 1)
        #expect(work.meterTable?.position(at: beatTime(frac(1, 4)))?.beat == 1)
    }

    @Test
    func move_withoutMeter_keepsTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0])

        try work.move(by: DirectedDuration(duration: BeatDuration.quarter, direction: .forward),
                      applyTo: [.tempo])

        #expect(work.meterTable == meterTable)
        #expect(work.beatTimeRange?.lowerBound == beatTime(frac(1, 4)))
    }

    @Test
    func move_wrongTimeBasisThrows() {
        var beatWork = Work(content: .empty(timeBasis: .beat, pitchNotation: .standard))
        var wallWork = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .beat)) {
            try wallWork.move(by: DirectedDuration(duration: beats(1), direction: .forward))
        }

        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try beatWork.move(by: DirectedDuration(duration: wallDuration(1_000), direction: .forward))
        }
    }
}
