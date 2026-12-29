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

struct WorkWarpTests {
}

// MARK: -

extension WorkWarpTests {
    @Test
    func unwarped_absoluteWall() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))
        tempoMap.insert(scoreTime: 4, tempo: Tempo(90))

        let timeConverter = TimeConverter(tempoMap: tempoMap)

        var table = NoteTable<WallTime, Frequency>()

        table.insert(attack: 1_000, duration: 1_000, pitch: Frequency(440))

        var dynamicMap = DynamicMap<WallTime>()

        dynamicMap.insert(time: 1_000, dynamic: .mf)

        var instrumentTable = InstrumentTable<WallTime>()

        instrumentTable.insert(time: 1_000, instrumentID: instrumentID("Piano"))

        var panMap = PanMap<WallTime>()

        panMap.insert(time: 1_000, pan: .center)

        let part = Part<WallTime, Frequency>(name: "Piano",
                                             noteTable: table,
                                             dynamicMap: dynamicMap,
                                             instrumentTable: instrumentTable,
                                             panMap: panMap)
        let work = Work(name: "Test",
                        content: .absoluteWall([part], KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        let result = try #require(work.unwarped(using: tempoMap))

        #expect(result.name == "Test")
        #expect(result.timeBasis == .score)
        #expect(result.tempoMap == tempoMap)

        guard case let .absoluteScore(parts, resultTempoMap, _, _) = result.content.cases
        else { Issue.record("Expected .absoluteScore content."); return }

        let expectedTime = timeConverter.scoreTime(at: 1_000)

        #expect(resultTempoMap == tempoMap)
        #expect(parts[0].strands[0].noteTable.notes.first?.attack == expectedTime)
        #expect(parts[0].dynamicMap.entries.first?.time == expectedTime)
        #expect(parts[0].instrumentTable.entries.first?.time == expectedTime)
        #expect(parts[0].panMap.entries.first?.time == expectedTime)
    }

    @Test
    func unwarped_convertsPedalTimes() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        let timeConverter = TimeConverter(tempoMap: tempoMap)

        var sustain = PedalTable<WallTime>()

        sustain.insert(time: 1_000, level: .up)
        sustain.insert(time: 1_000, level: .down)

        let part = Part<WallTime, Frequency>(name: "Piano", pedals: [.sustain: sustain])
        let work = Work(content: .absoluteWall([part], KeyTable()))

        let result = try #require(work.unwarped(using: tempoMap))

        guard case let .absoluteScore(parts, _, _, _) = result.content.cases
        else { Issue.record("Expected .absoluteScore content."); return }

        let expectedTime = timeConverter.scoreTime(at: 1_000)

        #expect(parts[0].pedals[.sustain]?.map(\.time) == [expectedTime, expectedTime])
        #expect(parts[0].pedals[.sustain]?.map(\.level) == [.up, .down])
    }

    @Test
    func unwarped_keepsExtras() throws {
        let part = Part<WallTime, Pitch>(name: "Violin", extras: makeChannelExtras(3))
        let work = Work(content: .standardWall([part], KeyTable()),
                        extras: makeTimeCodeExtras())

        let result = try #require(work.unwarped(using: TempoMap()))

        #expect(result.extras == work.extras)
        #expect(result.part(part.partID, as: Part<ScoreTime, Pitch>.self)?.extras == part.extras)
    }

    @Test
    func unwarped_keepsInfo() throws {
        let part = Part<WallTime, Pitch>(name: "Violin")
        let work = Work(content: .standardWall([part], KeyTable()),
                        info: makeWorkInfo())

        let result = try #require(work.unwarped(using: TempoMap()))

        guard case .standardScore = result.content.cases
        else { Issue.record("Expected .standardScore content."); return }

        #expect(result.info == work.info)
    }

    @Test
    func unwarped_keepsSMPTEStartTime() throws {
        let startTime = try #require(SMPTETime(string: "01:00:00:00", frameRate: .fps24))
        let work = Work(content: .standardWall([], KeyTable()),
                        smpteStartTime: startTime)

        #expect(work.unwarped(using: TempoMap())?.smpteStartTime == startTime)
    }

    @Test
    func unwarped_keyboardWall() {
        var table = NoteTable<WallTime, NoteNumber>()

        table.insert(attack: 1_000, duration: 1_000, pitch: NoteNumber(uintValue: 69).require())

        let part = Part<WallTime, NoteNumber>(name: "Piano", noteTable: table)
        let work = Work(content: .keyboardWall([part], KeyTable()))

        #expect(work.unwarped(using: TempoMap())?.timeBasis == .score)
    }

    @Test
    func unwarped_lockedWork_returnsUnlockedResult() throws {
        var work = Work(content: .standardWall([], KeyTable()))

        work.isLocked = true

        let result = try #require(work.unwarped(using: TempoMap()))

        #expect(result.isLocked == false)
    }

    @Test
    func unwarped_scoreTimeContent_returnsNil() {
        let tempoMap = TempoMap()

        #expect(Work(content: .absoluteScore([], tempoMap, MeterTable(), KeyTable())).unwarped(using: tempoMap) == nil)
        #expect(Work(content: .keyboardScore([], tempoMap, MeterTable(), KeyTable())).unwarped(using: tempoMap) == nil)
        #expect(Work(content: .standardScore([], tempoMap, MeterTable(), KeyTable())).unwarped(using: tempoMap) == nil)
    }

    @Test
    func unwarped_standardWall() {
        var table = NoteTable<WallTime, Pitch>()

        table.insert(attack: 1_000, duration: 1_000, pitch: .a4)

        let part = Part<WallTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardWall([part], KeyTable()))

        #expect(work.unwarped(using: TempoMap())?.timeBasis == .score)
    }

    @Test
    func unwarped_startsWithEmptyTable() throws {
        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "6/8")]),
                                     notes: [0])
        let wall = try #require(work.warped())
        let unwarped = try #require(wall.unwarped(using: TempoMap()))

        #expect(unwarped.meterTable == MeterTable())
    }

    @Test
    func varispeeded_convertsAStrandsOwnTables() throws {
        var tempoMap = TempoMap()
        var dynamicMap = DynamicMap<ScoreTime>()
        var instrumentTable = InstrumentTable<ScoreTime>()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))
        dynamicMap.insert(time: 1, dynamic: .p)
        instrumentTable.insert(time: 2, instrumentID: Fixtures.oboe)

        let part = Part<ScoreTime, Frequency>(name: "Piano",
                                              strands: [Strand(noteTable: NoteTable(),
                                                               instrumentTable: instrumentTable,
                                                               dynamicMap: dynamicMap)])
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)
        let result = try #require(try work.varispeeded())
        let strand = try #require(result.part(part.partID, as: Part<WallTime, Frequency>.self)).strands[0]
        let timeConverter = TimeConverter(tempoMap: tempoMap)

        #expect(strand.dynamicMap?.map(\.time) == [timeConverter.wallTime(at: 1)])
        #expect(strand.dynamicMap?.map(\.dynamic) == [.p])
        #expect(strand.instrumentTable?.map(\.time) == [timeConverter.wallTime(at: 2)])
        #expect(strand.instrumentTable?.map(\.instrumentID) == [Fixtures.oboe])
    }

    @Test
    func varispeeded_convertsKeyTimes() throws {
        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let work = try Work(content: .absoluteScore([Part(name: "Piano", noteTable: table)],
                                                    TempoMap(),
                                                    MeterTable(),
                                                    makeKeyTable([(0, 2), (1, -1)])))
        let result = try #require(try work.varispeeded())
        let converter = TimeConverter(tempoMap: TempoMap())

        #expect(result.wallKeyTable?.map(\.time) == [converter.wallTime(at: 0), converter.wallTime(at: 1)])
        #expect(result.wallKeyTable?.map(\.key) == [key(2), key(-1)])
    }

    @Test
    func varispeeded_convertsMapTimesButNotValues() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        let timeConverter = TimeConverter(tempoMap: tempoMap)

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        var dynamicMap = DynamicMap<ScoreTime>()

        dynamicMap.insert(time: 1, dynamic: .mf)

        var instrumentTable = InstrumentTable<ScoreTime>()

        instrumentTable.insert(time: 1, instrumentID: instrumentID("Piano"))

        var panMap = PanMap<ScoreTime>()

        panMap.insert(time: 1, pan: .center)

        let part = Part<ScoreTime, Frequency>(name: "Piano",
                                              noteTable: table,
                                              dynamicMap: dynamicMap,
                                              instrumentTable: instrumentTable,
                                              panMap: panMap)
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        let result = try #require(try work.varispeeded(normalTempo: Tempo(60)))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        let expectedTime = timeConverter.wallTime(at: 1)

        #expect(parts[0].dynamicMap.entries.first?.time == expectedTime)
        #expect(parts[0].dynamicMap.entries.first?.dynamic == .mf)
        #expect(parts[0].instrumentTable.entries.first?.time == expectedTime)
        #expect(parts[0].instrumentTable.entries.first?.instrumentID == instrumentID("Piano"))
        #expect(parts[0].panMap.entries.first?.time == expectedTime)
        #expect(parts[0].panMap.entries.first?.pan == .center)
    }

    @Test
    func varispeeded_convertsPedalTimes() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        let timeConverter = TimeConverter(tempoMap: tempoMap)

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 1, level: .down)
        sustain.insert(time: 2, level: .up)
        sustain.insert(time: 2, level: .down)

        let part = Part<ScoreTime, Frequency>(name: "Piano",
                                              noteTable: table,
                                              pedals: [.sustain: sustain])
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()))

        let result = try #require(try work.varispeeded(normalTempo: Tempo(60)))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        #expect(parts[0].pedals[.sustain]?.map(\.time) == [1, 2, 2].map { timeConverter.wallTime(at: ScoreTime($0)) })
        #expect(parts[0].pedals[.sustain]?.map(\.level) == [.down, .up, .down])
    }

    @Test
    func varispeeded_keepsExtras() throws {
        let part = Part<ScoreTime, Frequency>(name: "Violin", extras: makeChannelExtras(3))
        let work = Work(content: .absoluteScore([part], TempoMap(), MeterTable(), KeyTable()),
                        extras: makeTimeCodeExtras())

        let result = try #require(try work.varispeeded())

        #expect(result.extras == work.extras)
        #expect(result.part(part.partID, as: Part<WallTime, Frequency>.self)?.extras == part.extras)
    }

    @Test
    func varispeeded_keepsInfo() throws {
        let part = Part<ScoreTime, Frequency>(name: "Violin")
        let work = Work(content: .absoluteScore([part], TempoMap(), MeterTable(), KeyTable()),
                        info: makeWorkInfo())

        let result = try #require(try work.varispeeded())

        guard case .absoluteWall = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        #expect(result.info == work.info)
    }

    @Test
    func varispeeded_keepsSMPTEStartTime() throws {
        let startTime = try #require(SMPTETime(string: "01:00:00:00", frameRate: .fps24))
        let work = Work(content: .absoluteScore([], TempoMap(), MeterTable(), KeyTable()),
                        smpteStartTime: startTime)

        #expect(try work.varispeeded()?.smpteStartTime == startTime)
    }

    @Test
    func varispeeded_lockedWork_returnsUnlockedResult() throws {
        var work = Work(content: .absoluteScore([], TempoMap(), MeterTable(), KeyTable()))

        work.isLocked = true

        let result = try #require(try work.varispeeded())

        #expect(result.isLocked == false)
    }

    @Test
    func varispeeded_mapsHarpPedalTimes() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let part = Part<ScoreTime, Frequency>(name: "Harp",
                                              noteTable: table,
                                              harpPedals: HarpPedalFixture.makeTable())
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()))
        let result = try #require(try work.varispeeded(normalTempo: Tempo(60)))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        let timeConverter = TimeConverter(tempoMap: tempoMap)

        #expect(parts[0].harpPedals.map(\.time) == [0, 2, 4].map { timeConverter.wallTime(at: ScoreTime($0)) })
        #expect(parts[0].harpPedals.map(\.pedals) == HarpPedalFixture.tableSettings)
    }

    @Test
    func varispeeded_nonAbsoluteScoreContent_returnsNil() throws {
        #expect(try Work(content: .absoluteWall([], KeyTable())).varispeeded() == nil)
        #expect(try Work(content: .keyboardScore([], TempoMap(), MeterTable(), KeyTable())).varispeeded() == nil)
        #expect(try Work(content: .keyboardWall([], KeyTable())).varispeeded() == nil)
        #expect(try Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable())).varispeeded() == nil)
        #expect(try Work(content: .standardWall([], KeyTable())).varispeeded() == nil)
    }

    @Test
    func varispeeded_pitchOutOfRange_throwsTransformFailure() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(1))

        var table = NoteTable<ScoreTime, Frequency>()

        try table.insert(attack: 0, duration: 1, pitch: #require(Frequency(uintValue: 1)))

        let part = Part<ScoreTime, Frequency>(name: "Piano", noteTable: table)
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()))

        do {
            _ = try work.varispeeded(normalTempo: Tempo(60))

            Issue.record("Expected varispeeded(normalTempo:) to throw.")
        } catch {
            guard case let .transformFailure(kind, partID, detail) = error
            else { Issue.record("Expected .transformFailure, got \(error)."); return }

            #expect(kind == .varispeed)
            #expect(partID == part.partID)
            #expect(detail.contains("varispeed"))
        }
    }

    @Test
    func varispeeded_tempoAboveNormalShiftsPitchUp() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let part = Part<ScoreTime, Frequency>(name: "Piano", noteTable: table)
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()))

        let result = try #require(try work.varispeeded(normalTempo: Tempo(60)))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        let attackPitch = parts[0].strands[0].noteTable.notes.first?.startPitch

        #expect(try #require(attackPitch).numberValue > Frequency(440).numberValue)
    }

    @Test
    func varispeeded_tempoBelowNormalShiftsPitchDown() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(30))

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let part = Part<ScoreTime, Frequency>(name: "Piano", noteTable: table)
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()))

        let result = try #require(try work.varispeeded(normalTempo: Tempo(60)))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        let attackPitch = parts[0].strands[0].noteTable.notes.first?.startPitch

        #expect(try #require(attackPitch).numberValue < Frequency(440).numberValue)
    }

    @Test
    func varispeeded_tempoEqualToNormalPreservesPitch() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(60))

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let part = Part<ScoreTime, Frequency>(name: "Piano", noteTable: table)
        let work = Work(content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()))

        let result = try #require(try work.varispeeded(normalTempo: Tempo(60)))

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        #expect(parts[0].strands[0].noteTable.notes.first?.startPitch == Frequency(440))
    }

    @Test
    func warp_andUnwarp_convertKeyTimes() throws {
        let work = try makeKeyWork(makeKeyTable([(0, 2), (1, -1)]))
        let warped = try #require(work.warped())
        let converter = TimeConverter(tempoMap: TempoMap())
        let slower = TempoMap(defaultTempo: Tempo(60))
        let unwarped = try #require(warped.unwarped(using: slower))

        #expect(warped.scoreKeyTable == nil)
        #expect(warped.wallKeyTable?.map(\.time) == [converter.wallTime(at: 0), converter.wallTime(at: 1)])
        #expect(unwarped.scoreKeyTable?.map(\.time) == [scoreTime(0),
                                                        TimeConverter(tempoMap: slower).scoreTime(at: converter.wallTime(at: 1))])
        #expect(unwarped.scoreKeyTable?.map(\.key) == [key(2), key(-1)])
    }

    @Test
    func warped_absoluteScore() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        let timeConverter = TimeConverter(tempoMap: tempoMap)

        var table = NoteTable<ScoreTime, Frequency>()

        table.insert(attack: 1, duration: 1, pitch: Frequency(440))

        var dynamicMap = DynamicMap<ScoreTime>()

        dynamicMap.insert(time: 1, dynamic: .mf)

        var instrumentTable = InstrumentTable<ScoreTime>()

        instrumentTable.insert(time: 1, instrumentID: instrumentID("Piano"))

        var panMap = PanMap<ScoreTime>()

        panMap.insert(time: 1, pan: .center)

        let part = Part<ScoreTime, Frequency>(name: "Piano",
                                              noteTable: table,
                                              dynamicMap: dynamicMap,
                                              instrumentTable: instrumentTable,
                                              panMap: panMap)
        let work = Work(name: "Test",
                        content: .absoluteScore([part], tempoMap, MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        let result = try #require(work.warped())

        #expect(result.name == "Test")
        #expect(result.timeBasis == .wall)

        guard case let .absoluteWall(parts, _) = result.content.cases
        else { Issue.record("Expected .absoluteWall content."); return }

        let expectedTime = timeConverter.wallTime(at: 1)

        #expect(parts[0].strands[0].noteTable.notes.first?.attack == expectedTime)
        #expect(parts[0].dynamicMap.entries.first?.time == expectedTime)
        #expect(parts[0].instrumentTable.entries.first?.time == expectedTime)
        #expect(parts[0].panMap.entries.first?.time == expectedTime)
    }

    @Test
    func warped_dropsTable() throws {
        let work = try makeMeterWork(meterTable: makeMeterTable([(0, "6/8")]),
                                     notes: [0])

        #expect(try #require(work.warped()).meterTable == nil)
    }

    @Test
    func warped_keepsInfo() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        info: makeWorkInfo())

        let result = try #require(work.warped())

        guard case .standardWall = result.content.cases
        else { Issue.record("Expected .standardWall content."); return }

        #expect(result.info == work.info)
    }

    @Test
    func warped_keepsPlayers() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C4")])

        part.players = .section

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(try players(in: #require(work.warped())) == [.section])
    }

    @Test
    func warped_keepsRules() throws {
        let warped = try #require(makeRuledWork().warped())

        #expect(warped.interpretationRules == ruledWorkRules())
    }

    @Test
    func warped_keepsSMPTEStartTime() throws {
        let startTime = try #require(SMPTETime(string: "01:00:00:00", frameRate: .fps24))
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()),
                        smpteStartTime: startTime)

        #expect(work.warped()?.smpteStartTime == startTime)
    }

    @Test
    func warped_keepsTargetGrades() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C4")])

        part.targetGrade = .professional

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        targetGrade: .amateur)
        let warped = try #require(work.warped())

        #expect(warped.targetGrade == .amateur)
        #expect(warped.targetGrade(for: part.partID) == .professional)
    }

    @Test
    func warped_keyboardScore() {
        var table = NoteTable<ScoreTime, NoteNumber>()

        table.insert(attack: 1, duration: 1, pitch: NoteNumber(uintValue: 69).require())

        let part = Part<ScoreTime, NoteNumber>(name: "Piano", noteTable: table)
        let work = Work(content: .keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.warped()?.timeBasis == .wall)
    }

    @Test
    func warped_lockedWork_returnsUnlockedResult() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        work.isLocked = true

        let result = try #require(work.warped())

        #expect(result.isLocked == false)
    }

    @Test
    func warped_standardScore() {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 1, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.warped()?.timeBasis == .wall)
    }

    @Test
    func warped_wallTimeContent_returnsNil() {
        #expect(Work(content: .absoluteWall([], KeyTable())).warped() == nil)
        #expect(Work(content: .keyboardWall([], KeyTable())).warped() == nil)
        #expect(Work(content: .standardWall([], KeyTable())).warped() == nil)
    }

    @Test
    func warpedThenUnwarped_roundTrips() throws {
        // Constant tempo across two entries — keeps the score↔wall arithmetic rational so the
        // round trip is exact, matching `TimeConverterTests.roundTrip_multiEntry`'s own
        // convention of avoiding transcendental rounding error from an actual tempo change.
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))
        tempoMap.insert(scoreTime: 4, tempo: Tempo(120))

        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 1, duration: 1, pitch: .a4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        let warped = try #require(work.warped())
        let roundTripped = try #require(warped.unwarped(using: tempoMap))

        #expect(roundTripped.content.timeBasis == .score)

        guard case let .standardScore(originalParts, _, _, _) = work.content.cases,
              case let .standardScore(roundTrippedParts, _, _, _) = roundTripped.content.cases
        else { Issue.record("Expected .standardScore content."); return }

        #expect(roundTrippedParts[0].strands[0].noteTable.notes.first?.attack == originalParts[0].strands[0].noteTable.notes.first?.attack)
        #expect(roundTrippedParts[0].strands[0].noteTable.notes.first?.duration == originalParts[0].strands[0].noteTable.notes.first?.duration)
    }
}

// swiftlint:enable file_length
