// © 2025–2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkTransposeTests {
}

// MARK: -

extension WorkTransposeTests {
    @Test
    func transpose_absolute_flagOffKeepsKeys() throws {
        var work = try makeAbsoluteKeyWork()
        let interval = try DirectedInterval(interval: #require(Ratio(numberValue: frac(7, 4))), direction: .ascending)

        try work.transpose(by: interval, movesKeys: false)

        #expect(work.scoreKeyTable?.map(\.key) == [key(2)])
    }

    @Test
    func transpose_absolute_justFifthMovesKeys() throws {
        var work = try makeAbsoluteKeyWork()
        let fifth = try DirectedInterval(interval: #require(Ratio(numberValue: frac(3, 2))), direction: .ascending)

        try work.transpose(by: fifth)

        #expect(work.scoreKeyTable?.map(\.key) == [key(3)])
    }

    @Test
    func transpose_absolute_offSemitoneRemovesKeys() throws {
        for ratio in [frac(7, 4), Ratio(cents: 50).numberValue] {
            var work = try makeAbsoluteKeyWork()
            let interval = try DirectedInterval(interval: #require(Ratio(numberValue: ratio)), direction: .ascending)

            try work.transpose(by: interval)

            #expect(work.scoreKeyTable?.isEmpty == true)
        }
    }

    @Test
    func transpose_keyboard_movesKeysByKeySteps() throws {
        var work = try Work(content: .keyboardScore([], TempoMap(), MeterTable(), makeKeyTable([(0, -1)])))
        let up = try DirectedInterval(interval: #require(NoteDistance(uintValue: 1)), direction: .ascending)

        try work.transpose(by: up)

        #expect(work.scoreKeyTable?.map(\.key) == [key(-6)])
    }

    @Test
    func transpose_lockedWork_throwsAndLeavesWorkUnchanged() throws {
        var (work, partID) = makeLockedWorkSB()
        let interval = try #require(Pitch.c4.interval(to: .e4))
        let scoreTimeRange = work.scoreTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.transpose(by: interval, scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.transpose(by: interval)
        }

        #expect(work.scoreTimeRange == scoreTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func transpose_movesHarpMuffleStrings() throws {
        let part = try muffledHarpPart()
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        try work.transpose(by: #require(Pitch.c4.interval(to: .d4)))

        let transposed = try #require(work.part(part.partID, as: Part<ScoreTime, Pitch>.self))

        #expect(try transposed.harpMuffles.map(\.muffle) == [.bassWire, HarpMuffle(parsing: "E3 B3")])
    }

    @Test
    func transpose_standard_flagOffKeepsKeys() throws {
        var work = try makeKeyWork(makeKeyTable([(0, 2)]))

        try work.transpose(by: #require(Pitch.c4.interval(to: .d4)), movesKeys: false)

        #expect(try work.scoreKeyTable == makeKeyTable([(0, 2)]))
        #expect(work.pitchRange?.lowerBound as? Pitch == .d4)
    }

    @Test
    func transpose_standard_movesKeysKeepingMode() throws {
        var table = KeyTable<ScoreTime>()

        try table.insert(time: 0, key: key(-3), extras: sampleExtras("minor"))

        var work = makeKeyWork(table)

        try work.transpose(by: #require(Pitch.c4.interval(to: .d4)))

        #expect(work.scoreKeyTable?.first?.key == key(-1))
        #expect(work.scoreKeyTable?.first?.extras == sampleExtras("minor"))
    }

    @Test
    func transpose_strandScope_leavesTheOtherAndTheDynamics() throws {
        var work = ScopeFixture.work()
        let (rightHand, _) = ScopeFixture.hands(work)

        try work.transpose(by: DirectedInterval(interval: Interval.perfect8, direction: .ascending), scope: Work.Scope(strands: [rightHand]))

        let piano = ScopeFixture.piano(work)

        #expect(piano.strands[0].noteTable.map(\.startPitch) == [.e5, .g5])
        #expect(piano.strands[1].noteTable.map(\.startPitch) == [.c3])
        #expect(piano.dynamicMap.map(\.dynamic) == [.p])
        #expect(piano.strands[1].dynamicMap?.map(\.dynamic) == [.f])
    }

    @Test
    func transpose_wallTime_flagOffKeepsKeys() throws {
        var work = try makeWallKeyWork(makeWallKeyTable([(0, 0)]))

        try work.transpose(by: #require(Pitch.c4.interval(to: .d4)), movesKeys: false)

        #expect(try work.wallKeyTable == makeWallKeyTable([(0, 0)]))
    }

    @Test
    func transpose_wallTime_movesKeys() throws {
        var work = try makeWallKeyWork(makeWallKeyTable([(0, 0), (1_000, -1)]))

        try work.transpose(by: #require(Pitch.c4.interval(to: .d4)))

        #expect(work.wallKeyTable?.map(\.key) == [key(2), key(1)])
        #expect(work.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(1_000)])
    }

    @Test
    func transpose_wholeWork_transposesEveryPart() throws {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let interval = try #require(Pitch.c4.interval(to: .e4))

        try work.transpose(by: interval)

        #expect(work.pitchRange?.lowerBound as? Pitch == .e4)
    }

    @Test
    func transpose_wrongPitchNotationThrows() {
        var work = Work(content: .keyboardScore([], TempoMap(), MeterTable(), KeyTable()))

        let interval = DirectedInterval(interval: Interval.unison, direction: .same)

        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.transpose(by: interval)
        }
    }
}
