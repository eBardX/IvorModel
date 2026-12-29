// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorSMPTE
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// swiftlint:disable file_length

struct WorkConvertTests {
}

// MARK: -

extension WorkConvertTests {
    @Test
    func absoluteToKeyboard_default() throws {
        let work = makeWallWork(frequencies: [440, 220])

        let pitches = try keyboardWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .keyboard))

        #expect(pitches == [69, 57])
    }

    @Test
    func absoluteToKeyboard_keyMatchingWithin_rejectsDistantPitch() throws {
        let work = makeWallWork(frequencies: [440, 450])
        let context = Work.ConvertContext.default.keyMatching(.within(Ratio(cents: 5)))

        #expect(throws: try Work.Error.unconvertiblePitch(partID: firstAbsolutePartID(of: work))) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .keyboard,
                             context: context)
        }

        let pitches = try keyboardWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .keyboard,
                                                               context: context,
                                                               dropsUnconvertibleNotes: true))

        #expect(pitches == [69])
    }

    @Test
    func absoluteToKeyboard_rawLayout_needsNoTuningSystem() throws {
        let layout = try KeyboardLayout(ratios: (0..<12).map { Ratio(cents: Number($0) * 100) },
                                        equivalenceRatio: .octave,
                                        referenceFrequency: 415)
        let work = makeWallWork(frequencies: [415])
        let context = Work.ConvertContext().keyboardLayout(layout).keyMatching(.nearest)

        #expect(try keyboardWallPitches(of: work.convert(timeBasis: .wall,
                                                         pitchNotation: .keyboard,
                                                         context: context)) == [69])
    }

    @Test
    func absoluteToKeyboard_score_keepsTheScoreTables() throws {
        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))
        table.insert(attack: 1, duration: 1, pitch: Frequency(220))

        let work = Work(content: .absoluteScore([Part(name: "F", noteTable: table)],
                                                TempoMap(defaultTempo: Tempo(90)),
                                                MeterTable(),
                                                KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score,
                                                      pitchNotation: .keyboard))

        guard case let .keyboardScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected keyboard score content"); return }

        #expect(try #require(parts.first).strands[0].noteTable.map(\.startPitch.uintValue) == [69, 57])
        #expect(converted.tempoMap?.defaultTempo == Tempo(90))
    }

    @Test
    func absoluteToStandard_rawLayout_needsNoTuningSystem() throws {
        let layout = try KeyboardLayout(ratios: (0..<12).map { Ratio(cents: Number($0) * 100) },
                                        equivalenceRatio: .octave,
                                        referenceFrequency: 415)
        let work = makeWallWork(frequencies: [415])
        let context = Work.ConvertContext().keyboardLayout(layout).keyMatching(.nearest)

        #expect(try standardWallPitches(of: work.convert(timeBasis: .wall,
                                                         pitchNotation: .standard,
                                                         context: context)) == [.a4])
    }

    @Test
    func absoluteToStandard_score_keepsTheScoreTables() throws {
        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))
        table.insert(attack: 1, duration: 1, pitch: Frequency(220))

        let work = Work(content: .absoluteScore([Part(name: "F", noteTable: table)],
                                                TempoMap(defaultTempo: Tempo(90)),
                                                MeterTable(),
                                                KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score,
                                                      pitchNotation: .standard))

        guard case let .standardScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected standard score content"); return }

        #expect(try #require(parts.first).strands[0].noteTable.map(\.startPitch) == [.a4, .a3])
        #expect(converted.tempoMap?.defaultTempo == Tempo(90))
    }

    @Test
    func absoluteToStandard_spellsInContext() throws {
        let work = makeWallWork(frequencies: Fixtures.eMajorKeys.map(pianoFrequency(of:)))

        let pitches = try standardWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .standard))

        #expect(pitches[6] == "D#5")
    }

    @Test
    func absoluteToStandard_unconvertibleCompanion_failsOnlyItsOwnPart() throws {
        let flute = absoluteWallPart([440], name: "Flute")
        let oboe = absoluteWallPart([440, 450], name: "Oboe")
        let work = Work(content: .absoluteWall([flute, oboe], KeyTable()))
        let context = Work.ConvertContext.default.keyMatching(.within(Ratio(cents: 5)))

        #expect(throws: Work.Error.unconvertiblePitch(partID: oboe.partID)) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .standard,
                             context: context)
        }

        let converted = try #require(try work.convert(timeBasis: .wall,
                                                      pitchNotation: .standard,
                                                      context: context,
                                                      dropsUnconvertibleNotes: true))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard-wall content"); return }

        #expect(parts.map { $0.strands[0].noteTable.map(\.startPitch) } == [[.a4], [.a4]])
    }

    @Test
    func convert_convertsAStrandsOwnInstrumentTable() throws {
        var instrumentTable = InstrumentTable<ScoreTime>()

        instrumentTable.insert(time: 1, instrumentID: Fixtures.oboe)

        let part = Part<ScoreTime, Pitch>(name: "Piano",
                                          strands: [Strand(noteTable: NoteTable(), instrumentTable: instrumentTable)])
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)
        let wall = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))
        let wallPart = try #require(wall.part(part.partID, as: Part<WallTime, Pitch>.self))
        let wallTable = try #require(wallPart.strands[0].instrumentTable)

        #expect(wallTable.map(\.time) == [TimeConverter(tempoMap: TempoMap()).wallTime(at: 1)])
        #expect(wallTable.map(\.instrumentID) == [Fixtures.oboe])
    }

    @Test
    func convert_keepsInstrumentChangeTime() throws {
        let part = try renderingPart([WrittenNote(0, 1, "C4")])
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instrumentChangeTime: positiveSeconds(8))
        let wall = try #require(try work.convert(timeBasis: .wall, pitchNotation: .absolute))

        #expect(wall.instrumentChangeTime == positiveSeconds(8))
        #expect(work.warped()?.instrumentChangeTime == positiveSeconds(8))
        #expect(work.warped()?.unwarped(using: TempoMap())?.instrumentChangeTime == positiveSeconds(8))
    }

    @Test
    func convert_keepsNameAndSMPTEStartTime() throws {
        let startTime = try #require(SMPTETime(string: "01:00:00:00", frameRate: .fps24))
        let work = Work(name: "My Work",
                        content: .standardScore([], TempoMap(), MeterTable(), KeyTable()),
                        smpteStartTime: startTime)

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .absolute))

        #expect(result.name == "My Work")
        #expect(result.smpteStartTime == startTime)
    }

    @Test
    func convert_keepsPartExtrasAcrossPitchNotations() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin", extras: makeChannelExtras(3))
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .absolute))

        #expect(result.part(part.partID, as: Part<ScoreTime, Frequency>.self)?.extras == part.extras)
    }

    @Test
    func convert_keepsPlayers() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C4")])

        part.players = .section

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let wall = try #require(try work.convert(timeBasis: .wall, pitchNotation: .absolute))
        let score = try #require(try work.convert(timeBasis: .score, pitchNotation: .keyboard))

        #expect(players(in: wall) == [.section])
        #expect(players(in: score) == [.section])
    }

    @Test
    func convert_keepsStrandsAndConvertsTheirOwnTables() throws {
        let work = Work(content: .standardScore([makeTwoHandPiano()], TempoMap(), MeterTable(), KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .wall,
                                                      pitchNotation: .standard))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard wall content"); return }

        let part = try #require(parts.first)

        #expect(part.strandIDs == allStrandIDs(of: work))
        #expect(part.strands.map(\.noteTable.count) == [2, 1])
        #expect(part.strands[1].dynamicMap?.count == 1)
    }

    @Test
    func convert_keepsTargetGrades() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C4")])

        part.targetGrade = .professional

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        targetGrade: .amateur)
        let wall = try #require(try work.convert(timeBasis: .wall, pitchNotation: .absolute))

        #expect(wall.targetGrade == .amateur)
        #expect(wall.targetGrade(for: part.partID) == .professional)
    }

    @Test
    func convert_lockedWork_convertsPitchNotation() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        work.isLocked = true

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .absolute))

        #expect(result.pitchNotation == .absolute)
        #expect(!result.isLocked)
        #expect(work.isLocked)
        #expect(work.pitchNotation == .standard)
    }

    @Test
    func convert_lockedWork_convertsTimeBasis() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        work.isLocked = true

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .standard))

        #expect(result.timeBasis == .wall)
        #expect(!result.isLocked)
        #expect(work.timeBasis == .score)
    }

    @Test
    func convert_missingKeyboardLayout() {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let context = Work.ConvertContext()
            .pitchStandard(.a440)
            .tuningSystem(EqualTemperament.edo12)

        #expect(throws: Work.Error.missingKeyboardLayout) {
            try work.convert(timeBasis: .score,
                             pitchNotation: .keyboard,
                             context: context)
        }
    }

    @Test
    func convert_missingPitchStandard() {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let context = Work.ConvertContext().tuningSystem(EqualTemperament.edo12)

        #expect(throws: Work.Error.missingPitchStandard) {
            try work.convert(timeBasis: .score,
                             pitchNotation: .absolute,
                             context: context)
        }
    }

    @Test
    func convert_missingTuningSystem() {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.missingTuningSystem) {
            try work.convert(timeBasis: .score,
                             pitchNotation: .absolute,
                             context: Work.ConvertContext())
        }
    }

    @Test
    func convert_noOp_returnsNil() throws {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        let result = try work.convert(timeBasis: work.timeBasis,
                                      pitchNotation: work.pitchNotation)

        #expect(result == nil)
    }

    @Test
    func convert_pitchNotation_keepsInfo() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        info: makeWorkInfo())

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .absolute))

        guard case .absoluteScore = result.content.cases
        else { Issue.record("Expected .absoluteScore content."); return }

        #expect(result.info == work.info)
    }

    @Test
    func convert_pitchNotation_keepsTable() throws {
        let meterTable = try makeMeterTable([(0, "6/8")])
        let work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0])
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .keyboard))

        #expect(converted.meterTable == meterTable)
    }

    @Test
    func convert_pitchNotationConvertsGraceAndPartnerPitches() throws {
        let work = try makeOrnamentedStandardWork()
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .absolute))

        guard case let .absoluteScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected absolute score content"); return }

        let notes = try #require(parts.first?.strands[0].noteTable)
        let ornamented = try #require(notes.first { $0.ornamentation != nil })
        let d5 = try #require(notes.first { $0.ornamentation == nil }?.startPitch)

        //
        // The grace D5 converts as the plain D5 does; the written partner and the figure after
        // come through too.
        //
        #expect(ornamented.ornamentation?.graceBefore?.pitches == [d5])
        #expect(ornamented.ornamentation?.graceAfter?.pitches.count == 1)

        guard case let .step(.above, written?)? = ornamented.ornamentation?.ornament?.partner
        else { Issue.record("Expected a written partner"); return }

        #expect(written > ornamented.startPitch)
    }

    @Test
    func convert_pitchNotationDropsAPartnerThatLandsOnTheNote() throws {
        //
        // 445 Hz is closest to the same key as 440 Hz, so the written partner can't stay above
        // the note: it's dropped, and the partner follows its rule.
        //
        let work = try makeOrnamentedWallWork(graceBefore: Frequency(392), partner: Frequency(445))
        let converted = try #require(try work.convert(timeBasis: .wall, pitchNotation: .keyboard))
        let note = try #require(keyboardWallNotes(of: converted).first)

        #expect(note.ornamentation?.ornament?.partner == .step(.above, written: nil))
        #expect(note.ornamentation?.ornament?.sign == .trill)
    }

    @Test
    func convert_pitchNotationDropsOnlyTheUnconvertibleSlot() throws {
        let work = try makeOrnamentedWallWork(graceBefore: Frequency(450), partner: Frequency(494))
        let context = Work.ConvertContext.default.keyMatching(.within(Ratio(cents: 5)))

        #expect(throws: Work.Error.self) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .keyboard,
                             context: context)
        }

        //
        // The grace 450 Hz is no key within 5 cents, so with `dropsUnconvertibleNotes` only the
        // figure goes; 494 Hz is within 5 cents of B4, so the ornament stays.
        //
        let converted = try #require(try work.convert(timeBasis: .wall,
                                                      pitchNotation: .keyboard,
                                                      context: context,
                                                      dropsUnconvertibleNotes: true))
        let note = try #require(keyboardWallNotes(of: converted).first)

        #expect(note.ornamentation?.graceBefore == nil)
        #expect(note.ornamentation?.ornament?.partner == .step(.above, written: NoteNumber(uintValue: 71)))
    }

    @Test
    func convert_pitchNotationKeepsHarpPedals() throws {
        var part = HarpPedalFixture.makePart()

        part.harpMuffles.insert(time: 1, muffle: .all)

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let result = try #require(try work.convert(timeBasis: .score, pitchNotation: .absolute))
        let converted = try #require(result.part(part.partID, as: Part<ScoreTime, Frequency>.self))

        #expect(converted.harpPedals == part.harpPedals)
        #expect(converted.harpMuffles == part.harpMuffles)
    }

    @Test
    func convert_pitchNotationKeepsKeys() throws {
        let table = try makeKeyTable([(0, 2), (1, -1)])
        let work = makeKeyWork(table)
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .keyboard))

        #expect(converted.scoreKeyTable == table)
    }

    @Test
    func convert_pitchNotationKeepsMarksAndRules() throws {
        let converted = try #require(try makeRuledWork().convert(timeBasis: .score, pitchNotation: .absolute))

        guard case let .absoluteScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected absolute score content"); return }

        #expect(converted.interpretationRules == ruledWorkRules())
        #expect(parts.first?.interpretationRules == ruledPartRules())
        #expect(parts.first?.markTable.map(\.mark) == [.caesura(nil)])
    }

    @Test
    func convert_pitchNotationKeepsPedals() throws {
        var soft = PedalTable<ScoreTime>()

        soft.insert(time: 2, level: .down)

        let part = Part<ScoreTime, Pitch>(name: "Piano", pedals: [.soft: soft])
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .absolute))

        #expect(result.part(part.partID, as: Part<ScoreTime, Frequency>.self)?.pedals[.soft]?.map(\.time) == [2])
    }

    @Test
    func convert_pitchNotationKeepsWallKeys() throws {
        let keyTable = try makeWallKeyTable([(0, 2), (1_000, -1)])
        var noteTable = NoteTable<WallTime, Pitch>()

        noteTable.insert(attack: .zero, duration: wallDuration(500), pitch: .d4)

        let work = Work(content: .standardWall([Part(name: "Piano", noteTable: noteTable)], keyTable))
        let keyboard = try #require(try work.convert(timeBasis: .wall, pitchNotation: .keyboard))

        #expect(keyboard.wallKeyTable == keyTable)
    }

    @Test
    func convert_returnsNewWorkID() throws {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .absolute))

        #expect(result.workID != work.workID)
    }

    @Test
    func convert_scoreToWall_givesMeasuredTremolosARate() throws {
        let tremolo = try ScoreNotes.Ornamentation(ornament: ornament(.tremolo(.measured(2)), .repeat))
        let work = try renderingWork([renderingPart([WrittenNote(0, 1, .c4, tremolo)])])
        let converted = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard wall content"); return }

        //
        // Sixteenths: 16 per whole note at 60 quarters per minute is 4 per second.
        //
        #expect(parts.first?.strands[0].noteTable.first?.ornamentation?.ornament?.execution?.rate == .perSecond(notesPerSecond(4)))
    }

    @Test
    func convert_scoreToWall_keepsExtras() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin", extras: makeChannelExtras(3))
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        extras: makeTimeCodeExtras())

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .standard))

        #expect(result.extras == work.extras)
        #expect(result.part(part.partID, as: Part<WallTime, Pitch>.self)?.extras == part.extras)
    }

    @Test
    func convert_scoreToWall_keepsInfo() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        info: makeWorkInfo())

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .standard))

        guard case .standardWall = result.content.cases
        else { Issue.record("Expected .standardWall content."); return }

        #expect(result.info == work.info)
    }

    @Test
    func convert_scoreToWallMapsHarpPedalTimes() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        var part = HarpPedalFixture.makePart()

        part.harpMuffles.insert(time: 1, muffle: .bassWire)

        let work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard wall content"); return }

        let converter = TimeConverter(tempoMap: tempoMap)

        #expect(parts[0].harpPedals.map(\.time) == [0, 2, 4].map { converter.wallTime(at: ScoreTime($0)) })
        #expect(parts[0].harpPedals.map(\.pedals) == HarpPedalFixture.tableSettings)
        #expect(parts[0].harpMuffles.map(\.time) == [converter.wallTime(at: ScoreTime(1))])
        #expect(parts[0].harpMuffles.map(\.muffle) == [.bassWire])
    }

    @Test
    func convert_spellsAPartsStrandsTogether() throws {
        // A context-aware speller must hear both hands: the part's strands are spelled as one
        // sequence, so each note is spelled as it would be in one merged strand.
        let rightHand: [(Int, UInt)] = [(0, 66), (1, 70), (2, 73), (3, 70)]
        let leftHand: [(Int, UInt)] = [(0, 63), (1, 58), (2, 61), (3, 66)]
        let stranded = Work(content: .keyboardScore([Part(name: "Piano",
                                                          strands: [Strand(noteTable: makeKeyboardScoreNotes(rightHand)),
                                                                    Strand(noteTable: makeKeyboardScoreNotes(leftHand))])],
                                                    TempoMap(),
                                                    MeterTable(),
                                                    KeyTable()))
        let merged = Work(content: .keyboardScore([Part(name: "Piano", noteTable: makeKeyboardScoreNotes(rightHand + leftHand))],
                                                  TempoMap(),
                                                  MeterTable(),
                                                  KeyTable()))
        let strandedSpellings = try standardSpellings(of: stranded)
        let mergedSpellings = try standardSpellings(of: merged)

        #expect(strandedSpellings.count == 8)
        #expect(strandedSpellings == mergedSpellings)
    }

    @Test
    func convert_standardToAbsolute() throws {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .absolute))

        guard case let .absoluteScore(parts, _, _, _) = result.content.cases
        else {
            Issue.record("Expected absolute-score content")
            return
        }

        #expect(parts.first?.strands[0].noteTable.first?.startPitch == 440)
    }

    @Test
    func convert_standardToAbsolute_tuningSystemWithoutStandardNotation_throws() {
        let work = makeStandardScoreWork([(0, 1, .a4)])
        let context = Work.ConvertContext()
            .pitchStandard(.a440)
            .tuningSystem(EqualTemperament.bohlenPierce)

        #expect(throws: Work.Error.unsupportedStandardConversion) {
            try work.convert(timeBasis: .score,
                             pitchNotation: .absolute,
                             context: context)
        }
    }

    @Test
    func convert_standardToKeyboard() throws {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)
        table.insert(attack: 1, duration: 1, pitch: "B#3")

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .keyboard))

        guard case let .keyboardScore(parts, _, _, _) = result.content.cases
        else {
            Issue.record("Expected keyboard-score content")
            return
        }

        let pitches = parts.first?.strands[0].noteTable.map(\.startPitch)

        #expect(try pitches == [#require(NoteNumber(uintValue: 69)), #require(NoteNumber(uintValue: 60))])
        #expect(parts.first?.partID == part.partID)
    }

    @Test
    func convert_standardToKeyboard_dropsUnconvertibleNotes() throws {
        var table = NoteTable<WallTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)
        table.insert(attack: 1, duration: 1, pitch: "G#9")
        table.insert(attack: 2, duration: 1, pitch: "Cb-1")

        let part = Part<WallTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardWall([part], KeyTable()))

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .keyboard,
                                                   dropsUnconvertibleNotes: true))

        guard case let .keyboardWall(parts, _) = result.content.cases
        else {
            Issue.record("Expected keyboard-wall content")
            return
        }

        #expect(parts.first?.strands[0].noteTable.count == 1)
        #expect(parts.first?.strands[0].noteTable.first?.startPitch == NoteNumber(uintValue: 69))
    }

    @Test
    func convert_standardToKeyboard_unconvertiblePitch() {
        var table = NoteTable<WallTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)
        table.insert(attack: 1, duration: 1, pitch: "G#9")

        let part = Part<WallTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardWall([part], KeyTable()))

        #expect(throws: Work.Error.unconvertiblePitch(partID: part.partID)) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .keyboard)
        }
    }

    @Test
    func convert_standardToKeyboard_wall() throws {
        var table = NoteTable<WallTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: "C4")

        let part = Part<WallTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardWall([part], KeyTable()))

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .keyboard))

        guard case let .keyboardWall(parts, _) = result.content.cases
        else {
            Issue.record("Expected keyboard-wall content")
            return
        }

        #expect(parts.first?.strands[0].noteTable.first?.startPitch == NoteNumber(uintValue: 60))
    }

    @Test
    func convert_timeBasis_roundTripKeepsPedals() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 1, level: .down)
        sustain.insert(time: 3, level: .up)
        sustain.insert(time: 3, level: .down)
        sustain.insert(time: 5, level: .up)

        let part = Part<ScoreTime, Pitch>(name: "Piano", pedals: [.sustain: sustain])
        let work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))
        let timeConverter = TimeConverter(tempoMap: tempoMap)

        let wall = try #require(try work.convert(timeBasis: .wall,
                                                 pitchNotation: .standard))
        let wallPart = try #require(wall.part(part.partID, as: Part<WallTime, Pitch>.self))
        let wallTable = try #require(wallPart.pedals[.sustain])

        #expect(wallTable.map(\.time) == [1, 3, 3, 5].map { timeConverter.wallTime(at: ScoreTime($0)) })
        #expect(wallTable.map(\.level) == [.down, .up, .down, .up])

        let score = try #require(try wall.convert(timeBasis: .score,
                                                  pitchNotation: .standard))
        let scorePart = try #require(score.part(part.partID, as: Part<ScoreTime, Pitch>.self))
        let scoreTimes = try #require(scorePart.pedals[.sustain]?.map(\.time))

        //
        // The wall-time work has no tempo map of its own, so the times come back on a different
        // beat scale; what matters is that every entry, the re-pedal included, survives in order:
        //
        #expect(scoreTimes.count == 4)
        #expect(scoreTimes[0] < scoreTimes[1])
        #expect(scoreTimes[1] == scoreTimes[2])
        #expect(scoreTimes[2] < scoreTimes[3])
        #expect(scorePart.pedals[.sustain]?.map(\.level) == [.down, .up, .down, .up])
    }

    @Test
    func convert_timeBasis_scoreToWall() throws {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .standard))

        #expect(result.timeBasis == .wall)
        #expect(result.partCount == 1)
    }

    @Test
    func convert_timeBasis_wallToScore() throws {
        var table = NoteTable<WallTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .a4)

        let part = Part<WallTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardWall([part], KeyTable()))

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .standard))

        #expect(result.timeBasis == .score)
        #expect(result.partCount == 1)
    }

    @Test
    func convert_timeBasisConvertsKeyTimes() throws {
        let work = try makeKeyWork(makeKeyTable([(0, 2), (1, -1)]))
        let converter = TimeConverter(tempoMap: TempoMap())
        let wall = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))
        let wallKeys = try #require(wall.wallKeyTable)

        #expect(wall.scoreKeyTable == nil)
        #expect(wallKeys.map(\.time) == [converter.wallTime(at: 0), converter.wallTime(at: 1)])
        #expect(wallKeys.map(\.key) == [key(2), key(-1)])
        #expect(try wallKeys.map(\.entryID) == #require(work.scoreKeyTable).map(\.entryID))

        let score = try #require(try wall.convert(timeBasis: .score, pitchNotation: .standard))

        #expect(score.wallKeyTable == nil)
        #expect(score.scoreKeyTable?.map(\.time) == [scoreTime(0), scoreTime(1)])
        #expect(score.scoreKeyTable?.map(\.key) == [key(2), key(-1)])
    }

    @Test
    func convert_timeBasisConvertsOrnamentationAndMarks() throws {
        var work = try makeOrnamentedStandardWork()

        try work.modifyPart(work.partIDs[0], as: Part<ScoreTime, Pitch>.self) { part in
            part.markTable.insert(time: 1, mark: .fermata(Fermata(execution: FermataExecution(hold: .added(positiveDur(1, 8)))),
                                                          span: positiveDur(1, 4)))
        }

        let converted = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard wall content"); return }

        let converter = TimeConverter(tempoMap: TempoMap())
        let part = try #require(parts.first)
        let mark = try #require(part.markTable.first)
        let ornamented = try #require(part.strands[0].noteTable.first { $0.ornamentation != nil })

        #expect(mark.time == converter.wallTime(at: 1))
        #expect(mark.mark.span == converter.wallTime(at: scoreTime(frac(5, 4))) - converter.wallTime(at: 1))
        let graceLength = converter.wallTime(at: scoreTime(frac(1, 16))) - converter.wallTime(at: 0)

        #expect(ornamented.ornamentation?.graceBefore?.events.first?.length?.duration == graceLength)

        guard case let .fermata(fermata, _) = mark.mark,
              case let .added(hold)? = fermata.execution?.hold
        else { Issue.record("Expected a fermata with an added hold"); return }

        #expect(hold.duration == converter.wallTime(at: scoreTime(frac(9, 8))) - converter.wallTime(at: 1))
    }

    @Test
    func convert_timeBasisKeepsRules() throws {
        let converted = try #require(try makeRuledWork().convert(timeBasis: .wall, pitchNotation: .standard))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard wall content"); return }

        #expect(converted.interpretationRules == ruledWorkRules())
        #expect(parts.first?.interpretationRules == ruledPartRules())
    }

    @Test
    func convert_wallAndBack_startsWithEmptyTable() throws {
        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "6/8")]),
                                     notes: [0])
        let wall = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))
        let score = try #require(try wall.convert(timeBasis: .score, pitchNotation: .standard))

        #expect(wall.meterTable == nil)
        #expect(score.meterTable == MeterTable())
    }

    @Test
    func convert_wallToScore_convertsAStrandsOwnTables() throws {
        var dynamicMap = DynamicMap<WallTime>()
        var instrumentTable = InstrumentTable<WallTime>()

        dynamicMap.insert(time: wallTime(1_000), dynamic: .p)
        instrumentTable.insert(time: wallTime(2_000), instrumentID: Fixtures.oboe)

        let part = Part<WallTime, Pitch>(name: "Piano",
                                         strands: [Strand(noteTable: NoteTable(),
                                                          instrumentTable: instrumentTable,
                                                          dynamicMap: dynamicMap)])
        let work = Work(content: .standardWall([part], KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)
        let score = try #require(try work.convert(timeBasis: .score, pitchNotation: .standard))
        let strand = try #require(score.part(part.partID, as: Part<ScoreTime, Pitch>.self)).strands[0]
        let timeConverter = TimeConverter(tempoMap: TempoMap())

        #expect(strand.dynamicMap?.map(\.time) == [timeConverter.scoreTime(at: wallTime(1_000))])
        #expect(strand.dynamicMap?.map(\.dynamic) == [.p])
        #expect(strand.instrumentTable?.map(\.time) == [timeConverter.scoreTime(at: wallTime(2_000))])
        #expect(strand.instrumentTable?.map(\.instrumentID) == [Fixtures.oboe])
    }

    @Test
    func convert_wallToScore_keepsInfo() throws {
        let part = Part<WallTime, Pitch>(name: "Violin")
        let work = Work(content: .standardWall([part], KeyTable()),
                        info: makeWorkInfo())

        let result = try #require(try work.convert(timeBasis: .score,
                                                   pitchNotation: .standard))

        guard case .standardScore = result.content.cases
        else { Issue.record("Expected .standardScore content."); return }

        #expect(result.info == work.info)
    }

    @Test
    func convert_wallToScoreConvertsMarks() throws {
        var table = NoteTable<WallTime, Pitch>()
        var marks = MarkTable<WallTime>()

        table.insert(attack: wallTime(0), duration: wallDuration(2_000), pitch: .c4)
        marks.insert(time: wallTime(1_000), mark: .fermata(Fermata(), span: PositiveDuration(wallDuration(500)).unsafelyUnwrapped))

        let work = Work(content: .standardWall([Part(name: "Piano", noteTable: table, markTable: marks)], KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .standard))

        guard case let .standardScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected standard score content"); return }

        let mark = try #require(parts.first?.markTable.first)
        let converter = TimeConverter(tempoMap: TempoMap())
        let time = converter.scoreTime(at: wallTime(1_000))

        #expect(mark.time == time)
        #expect(mark.mark.span == converter.scoreTime(at: wallTime(1_500)) - time)
        #expect(mark.mark.span != nil)
    }

    @Test
    func convert_wallToScoreMapsHarpPedalTimes() throws {
        var harpPedals = HarpPedalTable<WallTime>()

        harpPedals.insert(time: wallTime(0), pedals: .allNatural)
        harpPedals.insert(time: wallTime(1_000), pedals: HarpPedalFixture.fSharp)

        let work = Work(content: .standardWall([Part(name: "Harp", harpPedals: harpPedals)], KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .standard))

        guard case let .standardScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected standard score content"); return }

        let converter = TimeConverter(tempoMap: TempoMap())

        #expect(parts[0].harpPedals.map(\.time) == [0, converter.scoreTime(at: wallTime(1_000))])
        #expect(parts[0].harpPedals.map(\.pedals) == [.allNatural, HarpPedalFixture.fSharp])
    }

    @Test
    func keyboardToAbsolute_default() throws {
        let work = makeWallWork(noteNumbers: [69, 81])

        let pitches = try absoluteWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .absolute))

        #expect(pitches == [440, 880])
    }

    @Test
    func keyboardToAbsolute_degreeLayout_requiresTuningSystem() throws {
        let work = makeWallWork(noteNumbers: [69])
        let context = Work.ConvertContext().keyboardLayout(.piano)

        #expect(throws: Work.Error.missingTuningSystem) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .absolute,
                             context: context)
        }
    }

    @Test
    func keyboardToAbsolute_partsConvertAsOnTheirOwn() throws {
        let horn = keyboardScorePart([.gSharp4], name: "Horn")
        let strings = keyboardScorePart(RespellFixture.eFlatContextPitches, from: 1, name: "Strings")
        let together = Work(content: .keyboardScore([horn, strings], TempoMap(), MeterTable(), KeyTable()))
        let converted = try #require(try together.convert(timeBasis: .score,
                                                          pitchNotation: .absolute))

        guard case let .absoluteScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected absolute-score content"); return }

        let expected = [horn, strings].map { part in
            part.strands[0].noteTable.map { pianoFrequency(of: $0.startPitch) }
        }

        #expect(parts.map { $0.strands[0].noteTable.map(\.startPitch) } == expected)
    }

    @Test
    func keyboardToAbsolute_portamento_convertsBothPitches() throws {
        var table = NoteTable<WallTime, NoteNumber>()

        table.insert(attack: 0, duration: 1, startPitch: 57, endPitch: 69)

        let work = Work(content: .keyboardWall([Part(name: "Synth", noteTable: table)], KeyTable()))

        let result = try #require(try work.convert(timeBasis: .wall,
                                                   pitchNotation: .absolute))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected absolute-wall content"); return }

        let note = try #require(parts.first?.strands[0].noteTable.first)

        #expect(note.startPitch == 220)
        #expect(note.endPitch == 440)
    }

    @Test
    func keyboardToAbsolute_rawLayout_needsNoTuningSystem() throws {
        let layout = try KeyboardLayout(ratios: (0..<12).map { Ratio(cents: Number($0) * 100) },
                                        equivalenceRatio: .octave,
                                        referenceFrequency: 415)
        let work = makeWallWork(noteNumbers: [69])
        let context = Work.ConvertContext().keyboardLayout(layout)

        let pitches = try absoluteWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .absolute,
                                                               context: context))

        #expect(pitches == [415])
    }

    @Test
    func keyboardToAbsolute_score_keepsTheScoreTables() throws {
        var table = NoteTable<ScoreTime, NoteNumber>()

        try table.insert(attack: 0, duration: 1, pitch: #require(NoteNumber(uintValue: 69)))
        try table.insert(attack: 1, duration: 1, pitch: #require(NoteNumber(uintValue: 81)))

        let work = Work(content: .keyboardScore([Part(name: "K", noteTable: table)],
                                                TempoMap(defaultTempo: Tempo(90)),
                                                MeterTable(),
                                                KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score,
                                                      pitchNotation: .absolute))

        guard case let .absoluteScore(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected absolute score content"); return }

        #expect(try #require(parts.first).strands[0].noteTable.map(\.startPitch) == [Frequency(440), Frequency(880)])
        #expect(converted.tempoMap?.defaultTempo == Tempo(90))
    }

    @Test
    func keyboardToStandard_companionsSteerTheSpelling() throws {
        let work = Work(content: .keyboardScore([keyboardScorePart([.gSharp4], name: "Horn"),
                                                 keyboardScorePart(RespellFixture.eFlatContextPitches, from: 1, name: "Strings")],
                                                TempoMap(),
                                                MeterTable(),
                                                KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score,
                                                      pitchNotation: .standard))

        //
        // Alone, the horn's one key would be G♯; alongside the strings' E♭ major, it's A♭.
        //
        #expect(RespellFixture.spelled([.gSharp4]) == [.gSharp4])
        #expect(try RespellFixture.pitches(converted, 0) == [.aFlat4])
        let spelledStrings = RespellFixture.spelled([.gSharp4] + RespellFixture.eFlatContextPitches).dropFirst()

        #expect(try RespellFixture.pitches(converted, 1) == Array(spelledStrings))
    }

    @Test
    func keyboardToStandard_degreeLayoutWithoutTwelveKeys_throws() {
        let work = makeWallWork(noteNumbers: [60])
        let context = Work.ConvertContext()
            .keyboardLayout(.bohlenPierce)
            .tuningSystem(EqualTemperament.bohlenPierce)

        #expect(throws: Work.Error.invalidKeyboardLayout(.notTwelveKeysPerOctave)) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .standard,
                             context: context)
        }
    }

    @Test
    func keyboardToStandard_matchesRespellingAlongsideEveryPart() throws {
        //
        // Converting to standard pitch spells each part alongside every other part, as respelling
        // does with every part as companions.
        //
        let sharps: [Pitch] = [.dSharp4, .g4, .aSharp4, .dSharp5]
        let horn: [Pitch] = [.gSharp4]
        let work = Work(content: .keyboardScore([keyboardScorePart(sharps, name: "Clarinet"),
                                                 keyboardScorePart(horn, name: "Horn")],
                                                TempoMap(),
                                                MeterTable(),
                                                KeyTable()))
        var converted = try #require(try work.convert(timeBasis: .score,
                                                      pitchNotation: .standard))
        let merged = try RespellFixture.spelled(interleaving: sharps, with: horn)

        #expect(try RespellFixture.pitches(converted, 0) == merged.first)
        #expect(try RespellFixture.pitches(converted, 1) == merged.second)

        try converted.respell(scope: .all,
                              alongside: .all)

        #expect(try RespellFixture.pitches(converted, 0) == merged.first)
        #expect(try RespellFixture.pitches(converted, 1) == merged.second)
    }

    @Test
    func keyboardToStandard_meantonePitchClassLayout_usesLayoutSpelling() throws {
        // On the meantone E♭–G♯ keyboard, the key between D and E is E♭, whatever the context.
        let work = makeWallWork(noteNumbers: Fixtures.eMajorKeys)
        let context = Work.ConvertContext()
            .keyboardLayout(.piano)
            .tuningSystem(LinearTemperament.quarterCommaMeantone)

        let pitches = try standardWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .standard,
                                                               context: context))

        #expect(pitches[6] == "Eb5")
    }

    @Test
    func keyboardToStandard_rawLayout_needsNoTuningSystem() throws {
        let layout = try KeyboardLayout(ratios: (0..<12).map { Ratio(cents: Number($0) * 100) },
                                        equivalenceRatio: .octave,
                                        referenceFrequency: 415)
        let work = makeWallWork(noteNumbers: [69])

        #expect(try standardWallPitches(of: work.convert(timeBasis: .wall,
                                                         pitchNotation: .standard,
                                                         context: Work.ConvertContext().keyboardLayout(layout))) == [.a4])
    }

    @Test
    func keyboardToStandard_spellsInContext() throws {
        let work = makeWallWork(noteNumbers: Fixtures.eMajorKeys)

        let pitches = try standardWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .standard))

        #expect(pitches[6] == "D#5")
    }

    @Test
    func keyboardToStandard_strandsKeepTheirOwnNotes() throws {
        //
        // The piano's hands alternate through the E♭-major line, from beat 1; the horn's key
        // sounds at beat 0. All seven notes are spelled as one sequence.
        //
        let context = RespellFixture.eFlatContextPitches
        let leftHand = keyboardScoreNotes(context.enumerated().filter { $0.offset.isMultiple(of: 2) }.map { (1 + $0.offset, $0.element) })
        let rightHand = keyboardScoreNotes(context.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map { (1 + $0.offset, $0.element) })
        let work = Work(content: .keyboardScore([keyboardScorePart([.gSharp4], name: "Horn"),
                                                 Part(name: "Piano",
                                                      strands: [Strand(name: "RH", noteTable: rightHand),
                                                                Strand(name: "LH", noteTable: leftHand)])],
                                                TempoMap(),
                                                MeterTable(),
                                                KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .score,
                                                      pitchNotation: .standard))
        let spelledContext = Array(RespellFixture.spelled([.gSharp4] + context).dropFirst())

        #expect(try RespellFixture.pitches(converted, 0) == [.aFlat4])
        let evenPitches = spelledContext.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
        let oddPitches = spelledContext.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map(\.element)

        #expect(try RespellFixture.pitches(converted, 1, strand: 0) == oddPitches)
        #expect(try RespellFixture.pitches(converted, 1, strand: 1) == evenPitches)
    }

    @Test
    func keyboardToStandard_timesSteerTheSpelling() throws {
        //
        // C E G C, then the key between G and A, and up to A, one note after another: the step up
        // makes it G♯.  Told only the notes, or with the step in another part, it's A♭.
        //
        let notes: [Pitch] = [.c4, .e4, .g4, .c5, .gSharp4, .a4, .f4, .c4]
        let score = Work(content: .keyboardScore([keyboardScorePart(notes, name: "Flute")],
                                                 TempoMap(),
                                                 MeterTable(),
                                                 KeyTable()))
        let split = Work(content: .keyboardScore([keyboardScorePart(Array(notes[..<5]), name: "Flute"),
                                                  keyboardScorePart(Array(notes[5...]), from: 5, name: "Oboe")],
                                                 TempoMap(),
                                                 MeterTable(),
                                                 KeyTable()))
        var wallNotes = NoteTable<WallTime, NoteNumber>()

        for (index, pitch) in notes.enumerated() {
            wallNotes.insert(attack: wallTime(UInt(index) * 500), duration: wallDuration(500), pitch: keyboardKey(of: pitch))
        }

        let wall = Work(content: .keyboardWall([Part(name: "Flute", noteTable: wallNotes)], KeyTable()))
        let scoreResult = try #require(try score.convert(timeBasis: .score, pitchNotation: .standard))
        let splitResult = try #require(try split.convert(timeBasis: .score, pitchNotation: .standard))
        let wallResult = try #require(try wall.convert(timeBasis: .wall, pitchNotation: .standard))
        let wallPart = try #require(wallResult.part(wallResult.partIDs[0], as: Part<WallTime, Pitch>.self))

        #expect(RespellFixture.spelled(notes)[4] == .aFlat4)
        #expect(try RespellFixture.pitches(scoreResult, 0)[4] == .gSharp4)
        #expect(try RespellFixture.pitches(splitResult, 0)[4] == .aFlat4)
        #expect(wallPart.strands[0].noteTable.map(\.startPitch)[4] == .gSharp4)
    }

    @Test
    func keyboardToStandard_twelveEDOPitchClassLayout_spellsInContext() throws {
        let work = makeWallWork(noteNumbers: Fixtures.eMajorKeys)
        let context = Work.ConvertContext()
            .keyboardLayout(.piano)
            .tuningSystem(EqualTemperament.edo12)

        let pitches = try standardWallPitches(of: work.convert(timeBasis: .wall,
                                                               pitchNotation: .standard,
                                                               context: context))

        #expect(pitches[6] == "D#5")
    }

    @Test
    func keyboardToStandard_wall_spellsAlongsideEveryPart() throws {
        let horn = keyboardWallPart([(0, .gSharp4)], name: "Horn")
        let strings = keyboardWallPart(RespellFixture.eFlatContextPitches.enumerated().map { (1 + $0.offset, $0.element) },
                                       name: "Strings")
        let converted = try #require(try Work(content: .keyboardWall([horn, strings], KeyTable())).convert(timeBasis: .wall,
                                                                                                           pitchNotation: .standard))

        guard case let .standardWall(parts, _) = converted.content.cases
        else { Issue.record("Expected standard-wall content"); return }

        #expect(parts[0].strands[0].noteTable.map(\.startPitch) == [.aFlat4])
    }

    @Test
    func standardToKeyboard_invalidKeyboardLayout() throws {
        let layout = try KeyboardLayout(pitchClasses: [.c, .d, .cSharp])
        let work = Work(content: .standardWall([Part<WallTime, Pitch>(name: "Piano")], KeyTable()))
        let context = Work.ConvertContext.default.keyboardLayout(layout)

        #expect(throws: Work.Error.invalidKeyboardLayout(.slotOutsidePeriod(index: 2))) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .keyboard,
                             context: context)
        }
    }
}

// swiftlint:enable file_length
