// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

// `Work.transpose(byOctaves:context:scope:)` and `Work.PlayabilityIssue.octaveShift`. Pitches are
// concert: a clarinet in B♭ sounds D3–B♭6 (see `PlayabilityFixture`).
struct WorkOctavesTests {
}

// MARK: -

extension WorkOctavesTests {
    @Test
    func octaveShift_aboveTheRange_movesDown() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C7")])

        #expect(try PlayabilityFixture.issues([part]).map(\.octaveShift) == [-1])
    }

    @Test
    func octaveShift_belowTheRange_movesUp() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C♯3")])

        #expect(try PlayabilityFixture.issues([part]).map(\.octaveShift) == [1])
    }

    @Test
    func octaveShift_fewestOctaves() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "E1")])

        #expect(try PlayabilityFixture.issues([part]).map(\.octaveShift) == [2])
    }

    @Test
    func octaveShift_glideMovesBothEnds() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "D4", endPitch: "C7")])

        #expect(try PlayabilityFixture.issues([part]).map(\.octaveShift) == [-1])
    }

    @Test
    func octaveShift_glideTooWide_isNil() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "D3", endPitch: "C7")])
        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.outsidePossibleRange])
        #expect(issues.map(\.octaveShift) == [nil])
    }

    @Test
    func octaveShift_keyboardLayoutWithoutOctavePeriod_isNil() throws {
        //
        // Quarter-tone keys: key n sounds 440 × 2^((n − 69) / 24) Hz. A frequency layout's period
        // is all 128 keys, so no move by it stays on the keyboard; on a piano, key 100 (E7) moves
        // down an octave, 12 keys.
        //
        let frequencies = try (0..<128).map { key in
            try #require(Frequency(numberValue: Number(floatLiteral: 440 * pow(2, Double(key - 69) / 24))))
        }
        let layout = try KeyboardLayout(frequencies: frequencies)
        var part = Part<ScoreTime, NoteNumber>(name: "Keys")

        try part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: #require(NoteNumber(uintValue: 121)))

        let quarterTone = try PlayabilityFixture.work(.keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))
            .playabilityIssues(context: .default.keyboardLayout(layout))

        part.strands[0].noteTable = NoteTable()

        try part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: #require(NoteNumber(uintValue: 100)))

        let piano = try PlayabilityFixture.work(.keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))
            .playabilityIssues()

        #expect(quarterTone.map(\.kind) == [.outsidePossibleRange])
        #expect(quarterTone.map(\.octaveShift) == [nil])
        #expect(piano.map(\.octaveShift) == [-1])
    }

    @Test
    func octaveShift_outOfReach_isNil() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C0")])

        #expect(try PlayabilityFixture.issues([part]).map(\.octaveShift) == [nil])
    }

    @Test
    func octaveShift_pedalNotice_isNil() throws {
        var part = try PlayabilityFixture.part([])

        part.pedals[.sustain] = PlayabilityFixture.pedalTable(downAt: [0])

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.severity) == [.notice])
        #expect(issues.map(\.octaveShift) == [nil])
    }

    @Test
    func octaveShift_warning_movesIntoTheTargetRange() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "A♭6")])
        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.outsideTargetRange(.professional)])
        #expect(issues.map(\.octaveShift) == [-1])
    }

    @Test
    func transposeByOctaves_absolute_doubles() throws {
        var part = Part<ScoreTime, Frequency>(name: "Tone")

        try part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: #require(Frequency(numberValue: 220)))

        var work = Work(content: .absoluteScore([part], TempoMap(), MeterTable(), KeyTable()))

        try work.transpose(byOctaves: 2, scope: .all)

        let notes = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Frequency>.self)?.strands[0].noteTable)

        #expect(try notes.map(\.startPitch) == [#require(Frequency(numberValue: 880))])
    }

    @Test
    func transposeByOctaves_absolute_failingPartway_changesNothing() throws {
        var work = try makeAbsoluteWallWork([(0, 1, [440])])
        let before = try encodedJSON(work)

        #expect(throws: Work.Error.self) {
            try work.transpose(byOctaves: 5_000, scope: .all)
        }

        #expect(try encodedJSON(work) == before)
    }

    @Test
    func transposeByOctaves_keyboard_movesByThePeriod() throws {
        var part = Part<ScoreTime, NoteNumber>(name: "Keys")

        try part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: #require(NoteNumber(uintValue: 60)))

        var work = Work(content: .keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))

        try work.transpose(byOctaves: -1, scope: .all)

        let notes = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, NoteNumber>.self)?.strands[0].noteTable)

        #expect(try notes.map(\.startPitch) == [#require(NoteNumber(uintValue: 48))])
    }

    @Test
    func transposeByOctaves_keyboard_periodWiderThanTheKeyboard_throwsTransformFailure() throws {
        let frequencies = try (0..<128).map { key in
            try #require(Frequency(numberValue: Number(floatLiteral: 440 * pow(2, Double(key - 69) / 24))))
        }
        let layout = try KeyboardLayout(frequencies: frequencies)
        var work = makeKeyboardScoreWork([60])

        let error = try #require(throws: Work.Error.self) {
            try work.transpose(byOctaves: 1,
                               context: .default.keyboardLayout(layout),
                               scope: .all)
        }

        guard case .transformFailure(kind: .transpose, partID: work.partIDs[0], detail: _) = error
        else { Issue.record("Unexpected error: \(error)"); return }
    }

    @Test(arguments: [11, -11, Int.max, Int.min])
    func transposeByOctaves_keyboard_tooFar_throwsTransformFailure(octaves: Int) throws {
        var work = makeKeyboardScoreWork([60])
        let before = try encodedJSON(work)

        //
        // The same error as for any other move that takes the note off the keyboard:
        //
        let expected = try #require(throws: Work.Error.self) {
            try work.transpose(by: DirectedInterval(interval: #require(NoteDistance(uintValue: 127)),
                                                    direction: .ascending))
        }

        #expect(throws: expected) {
            try work.transpose(byOctaves: octaves, scope: .all)
        }

        #expect(try encodedJSON(work) == before)
    }

    @Test
    func transposeByOctaves_keyboard_tooFar_withNoNotes_changesNothing() throws {
        var work = makeKeyboardScoreWork([])
        let before = try encodedJSON(work)

        try work.transpose(byOctaves: 11, scope: .all)

        #expect(try encodedJSON(work) == before)
    }

    @Test
    func transposeByOctaves_keyboard_withoutALayout_throws() {
        var work = makeKeyboardScoreWork([60])

        #expect(throws: Work.Error.missingKeyboardLayout) {
            try work.transpose(byOctaves: 1,
                               context: Work.ConvertContext(),
                               scope: .all)
        }
    }

    @Test(arguments: [5_000, Int.min])
    func transposeByOctaves_standard_failingPartway_changesNothing(octaves: Int) throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C4")])
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let before = try encodedJSON(work)

        #expect(throws: Work.Error.self) {
            try work.transpose(byOctaves: octaves, scope: .all)
        }

        #expect(try encodedJSON(work) == before)
    }

    @Test
    func transposeByOctaves_standard_onlyTheScopeAndNotTheKeys() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "C4"), WrittenNote(1, 1, "E4")])
        var keyTable = KeyTable<ScoreTime>()

        try keyTable.insert(time: 0, key: #require(Key.diatonic(fifths: 0, mode: .major)))
        part.name = "Line"

        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), keyTable))
        let notes = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)?.strands[0].noteTable)

        try work.transpose(byOctaves: -2, scope: Work.Scope(notes: [#require(notes.first).noteID]))

        let moved = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)?.strands[0].noteTable)

        #expect(try moved.map(\.startPitch) == [#require(Pitch(plain: "C2")), #require(Pitch(plain: "E4"))])
        #expect(try work.scoreKeyTable?.map(\.key) == [#require(Key.diatonic(fifths: 0, mode: .major))])
    }

    @Test
    func transposeByOctaves_zero_changesNothing() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C4")])
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let before = try encodedJSON(work)

        try work.transpose(byOctaves: 0, scope: .all)

        #expect(try encodedJSON(work) == before)
    }
}
