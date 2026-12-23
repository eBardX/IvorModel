// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkDetectKeysTests {
}

// MARK: -

extension WorkDetectKeysTests {
    @Test
    func detectedKeys_changes_landOnBarStarts() throws {
        let work = try makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 24) + majorScaleBars(tonic: 9, count: 24))],
                                            meterTable: fourFourMeterTable())
        let table = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(changes: .allowed(.usual)))

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(24)])
        #expect(table.map(\.key) == [key(2, .major), key(3, .major)])
        #expect(!table.hasExtras)
    }

    @Test
    func detectedKeys_changes_withoutBars_landOnWholeNotes() throws {
        // The music starts half a bar in, so its change, at 24½, is in mid-segment.
        let work = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 24) + majorScaleBars(tonic: 9, count: 24),
                                                               from: Number(1) / 2)])
        let table = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(changes: .allowed(.usual)))

        #expect(table.count == 2)
        #expect(table.first?.time == scoreTime(0))

        let change = try #require(table.last?.time.numberValue)

        #expect(change == 24 || change == 25)
    }

    @Test
    func detectedKeys_empty() throws {
        #expect(try makeKeyDetectionWork([]).detectedScoreKeys().isEmpty)
        #expect(try makeKeyDetectionWork([Part(name: "Empty", noteTable: NoteTable<ScoreTime, NoteNumber>())]).detectedScoreKeys().isEmpty)
    }

    @Test
    func detectedKeys_none_givesOneEntryAtTheFirstBarWithNotes() throws {
        // Two parts in D major, from bar 2.
        let work = try makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 8), from: 1),
                                             makeKeyboardScalePart(majorScaleBars(tonic: 2 - 12, count: 8), from: 1, name: "Bass")],
                                            meterTable: fourFourMeterTable())
        let table = try work.detectedScoreKeys()

        #expect(table.map(\.time) == [scoreTime(1)])
        #expect(table.map(\.key) == [key(2, .major)])
    }

    @Test
    func detectedKeys_pickup_putsTheEntryAtZero() throws {
        var meterTable = try fourFourMeterTable()

        try meterTable.setPickup(scoreDuration(Number(1) / 4))

        let work = makeKeyDetectionWork([makeKeyboardScalePart([(2 + 7, Number(1) / 4)] + majorScaleBars(tonic: 2, count: 4), from: 0)],
                                        meterTable: meterTable)

        #expect(try work.detectedScoreKeys().map(\.time) == [scoreTime(0)])
    }

    @Test
    func detectedKeys_pitchNotations_agree() throws {
        let music = majorScaleBars(tonic: 2, count: 4)
        var standard = NoteTable<ScoreTime, Pitch>()
        var absolute = NoteTable<ScoreTime, Frequency>()
        let spelling: [Int: Pitch] = [62: .d4, 64: .e4, 66: .fSharp4, 67: .g4, 69: .a4, 71: .b4, 73: .cSharp5, 74: .d5]
        var time: Number = 0

        for (number, duration) in music {
            let pitch = try #require(spelling[number + 60])

            standard.insert(attack: scoreTime(time), duration: scoreDuration(duration), pitch: pitch)
            absolute.insert(attack: scoreTime(time),
                            duration: scoreDuration(duration),
                            pitch: Frequency(uintValue: UInt(440_000_000 * pow(2, Double(number + 60 - 69) / 12))).require())

            time += duration
        }

        let keyboardWork = makeKeyDetectionWork([makeKeyboardScalePart(music)])
        let standardWork = Work(content: .standardScore([Part(name: "Flute", noteTable: standard)], TempoMap(), MeterTable(), KeyTable()))
        let absoluteWork = Work(content: .absoluteScore([Part(name: "Flute", noteTable: absolute)], TempoMap(), MeterTable(), KeyTable()))

        #expect(try keyboardWork.detectedScoreKeys().map(\.key) == [key(2, .major)])
        #expect(try standardWork.detectedScoreKeys().map(\.key) == [key(2, .major)])
        #expect(try absoluteWork.detectedScoreKeys().map(\.key) == [key(2, .major)])
    }

    @Test
    func detectedKeys_scope_choosesStrandsAndNotes() throws {
        let inD = Strand(noteTable: makeKeyboardScaleNotes(majorScaleBars(tonic: 2, count: 8)))
        let inBFlat = Strand(noteTable: makeKeyboardScaleNotes(majorScaleBars(tonic: 10, count: 8)))
        let work = makeKeyDetectionWork([Part(name: "Piano", strands: [inD, inBFlat])])
        let byStrand = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(scope: Work.Scope(strands: [inBFlat.strandID])))
        let byNotes = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(scope: Work.Scope(notes: inD.noteTable.map(\.noteID))))

        #expect(byStrand.map(\.key) == [key(-2, .major)])
        #expect(byNotes.map(\.key) == [key(2, .major)])
    }

    @Test
    func detectedKeys_scope_choosesTheParts() throws {
        let work = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 8)),
                                         makeKeyboardScalePart(majorScaleBars(tonic: 10, count: 8), name: "Horn")])
        let first = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(scope: Work.Scope(parts: [work.partIDs[0]])))
        let second = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(scope: Work.Scope(parts: [work.partIDs[1]])))

        #expect(first.map(\.key) == [key(2, .major)])
        #expect(second.map(\.key) == [key(-2, .major)])
    }

    @Test
    func detectedKeys_tiedNote_countsInEveryBar() throws {
        // Eight bars of C major, then a G-major chord from the last sixteenth of bar 8, held
        // through bars 9 to 16. Only the held notes can put a key on bars 9 to 16.
        var notes = makeKeyboardScaleNotes(majorScaleBars(tonic: 0, count: 8))

        for number in [67, 71, 74, 78] {
            notes.insert(attack: scoreTime(Number(127) / 16),
                         duration: scoreDuration(Number(129) / 16),
                         pitch: NoteNumber(uintValue: UInt(number)).require())
        }

        let work = try makeKeyDetectionWork([Part(name: "Organ", noteTable: notes)],
                                            meterTable: fourFourMeterTable())
        let table = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(changes: .allowed(.more)))

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(8)])
    }

    @Test
    func detectedKeys_unknownPart_throws() {
        let work = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 1))])
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            _ = try work.detectedScoreKeys(options: Work.KeyDetectionOptions(scope: Work.Scope(parts: [partID])))
        }
    }

    @Test
    func detectedKeys_wallTime_throws() {
        let work = Work(content: .keyboardWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            _ = try work.detectedScoreKeys()
        }
        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            _ = try work.simplifiedScoreKeys(sensitivity: .usual)
        }
    }

    @Test
    func detectedWallKeys_scoreTime_throws() {
        let work = makeKeyDetectionWork([])

        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            _ = try work.detectedWallKeys()
        }
        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            _ = try work.simplifiedWallKeys(sensitivity: .usual)
        }
    }

    @Test
    func detectedWallKeys_changes_landOnSegmentStarts() throws {
        // The change, at whole note 24, falls on a segment start.
        let scoreWork = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 24) + majorScaleBars(tonic: 9, count: 24))])
        let work = try #require(scoreWork.warped())
        let table = try work.detectedWallKeys(options: Work.KeyDetectionOptions(changes: .allowed(.usual)))
        let converter = TimeConverter(tempoMap: TempoMap())

        #expect(table.map(\.time) == [wallTime(0), converter.wallTime(at: scoreTime(24))])
        #expect(table.map(\.key) == [key(2, .major), key(3, .major)])
    }

    @Test
    func detectedWallKeys_segmentLength_isAdjustable() throws {
        let scoreWork = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 24) + majorScaleBars(tonic: 9, count: 24))])
        let work = try #require(scoreWork.warped())
        // The change, at 96 s, falls mid-segment, so it can only be found at 90 s or 100 s.
        let length = try #require(PositiveDuration(wallDuration(10_000)))
        let table = try work.detectedWallKeys(options: Work.KeyDetectionOptions(changes: .allowed(.more),
                                                                                wallSegmentLength: length))

        #expect(table.map(\.key) == [key(2, .major), key(3, .major)])
        #expect(table.allSatisfy { ($0.time.numberValue / 10).isInteger })
    }

    @Test
    func keyDetectionSegments_beforeTheFirstBar_usesWholeNotesFromZero() throws {
        var meterTable = MeterTable()

        try meterTable.insert(scoreTime: scoreTime(2), meter: #require(Meter(plain: "4/4")))

        let work = makeKeyDetectionWork([makeKeyboardScalePart([(0, 2)], from: Number(1) / 2)],
                                        meterTable: meterTable)
        let segments = try work.keyDetectionSegments(as: NoteNumber.self)
        let result = try #require(segments)

        #expect(result.starts == [scoreTime(0), scoreTime(1), scoreTime(2)])
        #expect(result.segments == [keyboardSegment([(60, 0.5)]),
                                    keyboardSegment([(60, 1)]),
                                    keyboardSegment([(60, 0.5)])])
    }

    @Test
    func keyDetectionSegments_freeBar_splitsIntoWholeNotes() throws {
        var meterTable = try fourFourMeterTable()

        try meterTable.insert(scoreTime: scoreTime(1), meter: .free)
        try meterTable.insert(scoreTime: scoreTime(4), meter: #require(Meter(plain: "4/4")))

        let work = makeKeyDetectionWork([makeKeyboardScalePart([(0, 5)])],
                                        meterTable: meterTable)
        let segments = try work.keyDetectionSegments(as: NoteNumber.self)
        let result = try #require(segments)

        #expect(result.starts == [scoreTime(0), scoreTime(1), scoreTime(2), scoreTime(3), scoreTime(4)])
        #expect(result.segments == Array(repeating: keyboardSegment([(60, 1)]),
                                         count: 5))
    }

    @Test
    func keyDetectionSegments_glide_countsHalfAtEachPitch() throws {
        var notes = NoteTable<ScoreTime, NoteNumber>()

        notes.insert(attack: scoreTime(0),
                     duration: scoreDuration(1),
                     startPitch: NoteNumber(uintValue: 60).require(),
                     endPitch: NoteNumber(uintValue: 62).require())

        let work = makeKeyDetectionWork([Part(name: "Trombone", noteTable: notes)])
        let segments = try work.keyDetectionSegments(as: NoteNumber.self)
        let result = try #require(segments)

        #expect(result.starts == [scoreTime(0)])
        #expect(result.segments == [keyboardSegment([(60, 0.5), (62, 0.5)])])
    }

    @Test
    func keyDetectionSegments_noNotes_isEmpty() throws {
        let segments = try makeKeyDetectionWork([]).keyDetectionSegments(as: NoteNumber.self)
        let result = try #require(segments)

        #expect(result.starts.isEmpty)
        #expect(result.segments.isEmpty)
    }

    @Test
    func keyDetectionSegments_noteAcrossABarLine_countsInBoth() throws {
        let work = try makeKeyDetectionWork([makeKeyboardScalePart([(0, 1)], from: Number(1) / 2)],
                                            meterTable: fourFourMeterTable())
        let segments = try work.keyDetectionSegments(as: NoteNumber.self)
        let result = try #require(segments)

        #expect(result.starts == [scoreTime(0), scoreTime(1)])
        #expect(result.segments == [keyboardSegment([(60, 0.5)]),
                                    keyboardSegment([(60, 0.5)])])
    }

    @Test
    func keyDetectionSegments_otherPitchType_isNil() throws {
        let work = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 1))])

        #expect(try work.keyDetectionSegments(as: Pitch.self) == nil)
    }

    @Test
    func keyDetectionSegments_wallTime_throws() {
        let work = Work(content: .keyboardWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            _ = try work.keyDetectionSegments(as: NoteNumber.self)
        }
    }

    @Test
    func simplifiedKeys_changeInEveryBar_keepsThePredominantKey() throws {
        var keyTable = KeyTable<ScoreTime>()
        let extras = Extras(elements: [Extra(name: "editorial")])
        let firstID = try keyTable.insert(time: scoreTime(0), key: key(2, .major), extras: extras)

        for bar in 1..<16 {
            try keyTable.insert(time: scoreTime(Number(bar)), key: key(bar.isMultiple(of: 2) ? 2 : 3, .major))
        }

        let work = try makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 16))],
                                            meterTable: fourFourMeterTable(),
                                            keyTable: keyTable)
        let simplified = try work.simplifiedScoreKeys(sensitivity: .usual)

        #expect(simplified.map(\.entryID) == [firstID])
        #expect(simplified.first?.extras == extras)
    }

    @Test
    func simplifiedKeys_keepsRealChanges_inMidBar() throws {
        var keyTable = KeyTable<ScoreTime>()
        let firstID = try keyTable.insert(time: scoreTime(0), key: key(2, .major))
        let secondID = try keyTable.insert(time: scoreTime(Number(49) / 2), key: key(3, .major))

        let work = try makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 24) + majorScaleBars(tonic: 9, count: 24))],
                                            meterTable: fourFourMeterTable(),
                                            keyTable: keyTable)
        let simplified = try work.simplifiedScoreKeys(sensitivity: .usual)

        #expect(simplified.map(\.entryID) == [firstID, secondID])
        #expect(simplified.map(\.time) == [scoreTime(0), scoreTime(Number(49) / 2)])
    }

    @Test
    func simplifiedKeys_pitchNotations_agree() throws {
        var keyTable = KeyTable<ScoreTime>()
        let firstID = try keyTable.insert(time: scoreTime(0), key: key(2, .major))

        for bar in 1..<16 {
            try keyTable.insert(time: scoreTime(Number(bar)), key: key(bar.isMultiple(of: 2) ? 2 : 3, .major))
        }

        let keyboardWork = try makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 16))],
                                                    meterTable: fourFourMeterTable(),
                                                    keyTable: keyTable)

        for pitchNotation in [PitchNotation.absolute, .standard] {
            let work = try #require(try keyboardWork.convert(timeBasis: .score, pitchNotation: pitchNotation))

            #expect(try work.simplifiedScoreKeys(sensitivity: .usual).map(\.entryID) == [firstID])
        }
    }

    @Test
    func simplifiedKeys_smallTables_comeBackUnchanged() throws {
        var keyTable = KeyTable<ScoreTime>()

        try keyTable.insert(time: scoreTime(1), key: key(-3, .minor))

        let music = [makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 4))]

        #expect(try makeKeyDetectionWork(music).simplifiedScoreKeys(sensitivity: .fewer) == KeyTable())
        #expect(try makeKeyDetectionWork(music, keyTable: keyTable).simplifiedScoreKeys(sensitivity: .fewer) == keyTable)
    }

    @Test
    func simplifiedKeys_unknownPart_throws() {
        let work = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 1))])
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            _ = try work.simplifiedScoreKeys(sensitivity: .usual,
                                             scope: Work.Scope(parts: [partID]))
        }
    }

    @Test
    func simplifiedWallKeys_changeInEverySegment_keepsThePredominantKey() throws {
        let scoreWork = makeKeyDetectionWork([makeKeyboardScalePart(majorScaleBars(tonic: 2, count: 8))])
        var work = try #require(scoreWork.warped())
        let keyTable = try makeWallKeyTable([(0, 2), (2_000, -1), (4_000, 2), (6_000, -1)])

        _ = try work.modifyWallKeyTable { $0 = keyTable }

        let simplified = try work.simplifiedWallKeys(sensitivity: .usual)

        #expect(simplified.map(\.key) == [key(2)])
        #expect(simplified.first?.entryID == work.wallKeyTable?.first?.entryID)
    }
}
