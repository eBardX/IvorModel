// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkInvertTests {
}

// MARK: -

extension WorkInvertTests {
    @Test
    func invert_absolute_removesKeys() throws {
        var part = Part<ScoreTime, Frequency>(name: "Sine")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: 440)
        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: 660)

        let content = try Work.Content.absoluteScore([part], TempoMap(), MeterTable(), makeKeyTable([(0, 2)]))
        var removed = Work(content: content)
        var kept = Work(content: content)

        let range: ClosedRange<Frequency> = 440...660

        try removed.invert(around: range)
        try kept.invert(around: range, movesKeys: false)

        #expect(removed.scoreKeyTable?.isEmpty == true)
        #expect(kept.scoreKeyTable?.map(\.key) == [key(2)])
    }

    @Test
    func invert_keyboard_flagOffKeepsKeys() throws {
        var part = Part<ScoreTime, NoteNumber>(name: "Piano")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: 60)
        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: 67)

        var work = try Work(content: .keyboardScore([part], TempoMap(), MeterTable(), makeKeyTable([(0, 1)])))
        let range: ClosedRange<NoteNumber> = 60...67

        try work.invert(around: range, movesKeys: false)

        let inverted = try #require(work.part(part.partID, as: Part<ScoreTime, NoteNumber>.self))

        #expect(inverted.strands[0].noteTable.map(\.startPitch) == [67, 60])
        #expect(work.scoreKeyTable?.map(\.key) == [key(1)])
    }

    @Test
    func invert_keyboard_invertsKeys() throws {
        var part = Part<ScoreTime, NoteNumber>(name: "Piano")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: 60)
        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: 67)

        var work = try Work(content: .keyboardScore([part], TempoMap(), MeterTable(), makeKeyTable([(0, 1)])))
        let range: ClosedRange<NoteNumber> = 60...67

        try work.invert(around: range)

        #expect(work.scoreKeyTable?.map(\.key) == [key(-4)])
    }

    @Test
    func invert_lockedWork_throwsAndLeavesWorkUnchanged() {
        var (work, partID) = makeLockedWorkSB()
        let scoreTimeRange = work.scoreTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.invert(around: nil as ClosedRange<Pitch>?, scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.invert(around: nil as ClosedRange<Pitch>?)
        }

        #expect(work.scoreTimeRange == scoreTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func invert_standard_flagOffKeepsKeys() throws {
        var work = try makeKeyWork(makeKeyTable([(0, 1)]))

        try work.invert(around: Pitch.c4...Pitch.g4, movesKeys: false)

        #expect(work.scoreKeyTable?.map(\.key) == [key(1)])
    }

    @Test
    func invert_standard_invertsKeysAndMapsMode() throws {
        var table = KeyTable<ScoreTime>()

        try table.insert(time: 0, key: key(1, .major), extras: sampleExtras("kept"))

        var work = makeKeyWork(table, pitches: [.c4, .g4])

        try work.invert(around: Pitch.c4...Pitch.g4)

        #expect(work.scoreKeyTable?.first?.key == key(-4, .phrygian))
        #expect(work.scoreKeyTable?.first?.extras == sampleExtras("kept"))
    }

    @Test
    func invert_standard_somePartsWithFlag() throws {
        var bass = Part<ScoreTime, Pitch>(name: "Bass")
        var treble = Part<ScoreTime, Pitch>(name: "Treble")

        bass.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c3)
        treble.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .g4)

        let content = try Work.Content.standardScore([bass, treble], TempoMap(), MeterTable(), makeKeyTable([(0, 0)]))
        var moved = Work(content: content)
        var kept = Work(content: content)

        var optedIn = Work(content: content)

        //
        // The keys are the whole work's, so inverting one part leaves them, unless they're
        // opted in with `alsoCarry`, and `movesKeys` is on.
        //
        try moved.invert(around: Pitch.c4...Pitch.g4, scope: Work.Scope(parts: [treble.partID]))
        try kept.invert(around: Pitch.c4...Pitch.g4, movesKeys: false, alsoCarry: .key, scope: Work.Scope(parts: [treble.partID]))
        try optedIn.invert(around: Pitch.c4...Pitch.g4, alsoCarry: .key, scope: Work.Scope(parts: [treble.partID]))

        #expect(moved.scoreKeyTable?.map(\.key) == [key(0)])
        #expect(kept.scoreKeyTable?.map(\.key) == [key(0)])
        #expect(optedIn.scoreKeyTable?.map(\.key) == [key(-3)])
    }

    @Test
    func invert_wallTime_invertsKeys() throws {
        var table = KeyTable<WallTime>()

        try table.insert(time: .zero, key: key(1, .major))

        var work = makeWallKeyWork(table, pitches: [.c4, .g4])

        try work.invert(around: Pitch.c4...Pitch.g4)

        #expect(work.wallKeyTable?.first?.key == key(-4, .phrygian))
    }

    @Test
    func invert_wholeWork_invertsEveryPart() throws {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .e4)

        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        try work.invert(around: nil as ClosedRange<Pitch>?)

        #expect(work.pitchRange != nil)
    }

    @Test
    func invert_wrongPitchNotationThrows() {
        var work = Work(content: .keyboardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.invert(around: nil as ClosedRange<Pitch>?)
        }
    }
}
