// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkQuantizeTests {
}

// MARK: -

extension WorkQuantizeTests {
    @Test
    func quantize_absoluteWall_wrongTimeBasisThrows() {
        var work = Work(content: .absoluteWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .beat)) {
            try work.quantize(to: [1])
        }
    }

    @Test
    func quantize_emptyFactorsThrowsEmptyQuantizationFactors() {
        var work = Work(content: .standardBeat([], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.emptyQuantizationFactors) {
            try work.quantize(to: [])
        }
    }

    @Test
    func quantize_invalidFactorThrowsInvalidQuantizationFactor() {
        var work = Work(content: .standardBeat([], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.invalidQuantizationFactor(0)) {
            try work.quantize(to: [0])
        }
    }

    @Test
    func quantize_keyboardWall_wrongTimeBasisThrows() {
        var work = Work(content: .keyboardWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .beat)) {
            try work.quantize(to: [1])
        }
    }

    @Test
    func quantize_leavesTableAlone() throws {
        //
        // An entry off the quantize grid stays put: meters mark notation, not sound.
        //
        let meterTable = try makeMeterTable([(0, "4/4"), (frac(1, 3), "3/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [frac(1, 3)])

        try work.quantize(to: [4], applyTo: .all)

        #expect(work.meterTable == meterTable)
        #expect(work.beatTimeRange?.lowerBound == beatTime(frac(1, 4)))
    }

    @Test
    func quantize_lockedWork_throwsAndLeavesWorkUnchanged() {
        var (work, partID) = makeLockedWorkSB()
        let beatTimeRange = work.beatTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.quantize(to: [1], scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.quantize(to: [1])
        }

        #expect(work.beatTimeRange == beatTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func quantize_neverTouchesKeyTable() throws {
        let table = try makeKeyTable([(0, 2), (frac(1, 3), -1)])
        var work = makeKeyWork(table)

        try work.quantize(to: [4])

        #expect(work.beatKeyTable == table)
    }

    @Test
    func quantize_noteIDs_restrictsAffectedNotes() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        let noteID1 = part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)
        let noteID2 = part.strands[0].noteTable.insert(attack: BeatTime(4.49), duration: 1, pitch: .d4)

        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1], scope: Work.Scope(notes: [noteID1]))

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        var attacksByID: [NoteID: BeatTime] = [:]

        for note in parts[0].strands[0].noteTable {
            attacksByID[note.noteID] = note.attack
        }

        #expect(attacksByID[noteID1] == 0)
        #expect(attacksByID[noteID2] == BeatTime(4.49))
    }

    @Test
    func quantize_partIDs_invalidFactorsLeavesWorkUnchanged() {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)

        let partIDs: Set<PartID> = [part.partID]
        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.emptyQuantizationFactors) {
            try work.quantize(to: [], scope: Work.Scope(parts: partIDs))
        }

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        #expect(parts[0].strands[0].noteTable.timeRange?.lowerBound == BeatTime(0.49))
    }

    @Test
    func quantize_partIDs_snapsOnlyTargetedParts() throws {
        var part1 = Part<BeatTime, Pitch>(name: "Violin")
        var part2 = Part<BeatTime, Pitch>(name: "Cello")

        part1.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)
        part2.strands[0].noteTable.insert(attack: BeatTime(4.49), duration: 1, pitch: .e4)

        let partIDs: Set<PartID> = [part1.partID]
        var work = Work(content: .standardBeat([part1, part2], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1], scope: Work.Scope(parts: partIDs))

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        #expect(parts[0].strands[0].noteTable.timeRange?.lowerBound == 0)
        #expect(parts[1].strands[0].noteTable.timeRange?.lowerBound == BeatTime(4.49))
    }

    @Test
    func quantize_singlePart_snapsOnlyThatPart() throws {
        var part1 = Part<BeatTime, Pitch>(name: "Violin")
        var part2 = Part<BeatTime, Pitch>(name: "Cello")

        part1.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)
        part2.strands[0].noteTable.insert(attack: BeatTime(4.49), duration: 1, pitch: .e4)

        let targetID = part1.partID
        var work = Work(content: .standardBeat([part1, part2], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1], scope: Work.Scope(parts: [targetID]))

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        #expect(parts[0].strands[0].noteTable.timeRange?.lowerBound == 0)
        #expect(parts[1].strands[0].noteTable.timeRange?.lowerBound == BeatTime(4.49))
    }

    @Test
    func quantize_snapsRampEndWithItsStart() throws {
        //
        // `rampDuration` is in beats from the ramp's start entry. A 60→120 ramp over 0.25–1.75,
        // quantized to whole beats, runs 0–2: both ends snap, as a note's attack and release do,
        // so the duration becomes 2.
        //
        let t60 = Tempo(60)
        let t120 = Tempo(120)
        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: BeatTime(0.25),
                        tempo: t60,
                        extras: Extras(elements: [Extra(name: Extra.rampStartTempo.name, values: [.double(60)]),
                                                  Extra(name: Extra.rampEndTempo.name, values: [.double(120)]),
                                                  Extra(name: Extra.rampDuration.name, values: [.double(1.5)])]))
        tempoMap.insert(beatTime: BeatTime(1.75), tempo: t120)

        var work = Work(content: .standardBeat([Part<BeatTime, Pitch>(name: "Violin")], tempoMap, MeterTable(), KeyTable()))

        try work.quantize(to: [1], applyTo: .tempo)

        let entries = Array(work.tempoMap ?? TempoMap())

        #expect(entries.map(\.beatTime) == [0, 2])
        #expect(extraValues(.rampStartTempo, in: entries.first?.extras) == [.double(60)])
        #expect(extraValues(.rampEndTempo, in: entries.first?.extras) == [.double(120)])
        #expect(extraValues(.rampDuration, in: entries.first?.extras) == [.double(2)])
    }

    @Test
    func quantize_unknownPartID_throws() throws {
        let part = Part<BeatTime, Pitch>(name: "Violin")
        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))
        let unknownID = PartID()

        #expect(throws: Work.Error.unknownPartID(unknownID)) {
            try work.quantize(to: [1], scope: Work.Scope(parts: [unknownID]))
        }
        #expect(work.partCount == 1)
    }

    @Test
    func quantize_wholeWork_absoluteBeat_snapsEveryPart() throws {
        var part = Part<BeatTime, Frequency>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: Frequency(440))

        var work = Work(content: .absoluteBeat([part], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1])

        #expect(work.beatTimeRange?.lowerBound == 0)
    }

    @Test
    func quantize_wholeWork_applyToCarriesSelectedMap() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0.49, dynamic: .mp)

        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1], applyTo: .dynamic)

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        var dynamicTimes: [BeatTime] = []

        for entry in parts[0].dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes == [0])
    }

    @Test
    func quantize_wholeWork_applyToTempoCarriesTempoMap() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: BeatTime(0.49), tempo: .default)

        var work = Work(content: .standardBeat([part], tempoMap, MeterTable(), KeyTable()))

        try work.quantize(to: [1], applyTo: .tempo)

        guard case let .standardBeat(_, newTempoMap, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        var tempoBeatTimes: [BeatTime] = []

        for entry in newTempoMap {
            tempoBeatTimes.append(entry.beatTime)
        }

        #expect(tempoBeatTimes == [0])
    }

    @Test
    func quantize_wholeWork_defaultApplyToCarriesMaps() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)
        part.dynamicMap.insert(time: 0.49, dynamic: .mp)

        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1])

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        var dynamicTimes: [BeatTime] = []

        for entry in parts[0].dynamicMap {
            dynamicTimes.append(entry.time)
        }

        #expect(dynamicTimes == [0])
    }

    @Test
    func quantize_wholeWork_defaultApplyToCarriesTempoMap() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: BeatTime(0.49), tempo: .default)

        var work = Work(content: .standardBeat([part], tempoMap, MeterTable(), KeyTable()))

        try work.quantize(to: [1])

        guard case let .standardBeat(_, newTempoMap, _, _) = work.content.cases
        else { Issue.record("Expected .standardBeat content."); return }

        var tempoBeatTimes: [BeatTime] = []

        for entry in newTempoMap {
            tempoBeatTimes.append(entry.beatTime)
        }

        #expect(tempoBeatTimes == [0])
    }

    @Test
    func quantize_wholeWork_keyboardBeat_snapsEveryPart() throws {
        var part = Part<BeatTime, NoteNumber>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: NoteNumber(60))

        var work = Work(content: .keyboardBeat([part], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1])

        #expect(work.beatTimeRange?.lowerBound == 0)
    }

    @Test
    func quantize_wholeWork_standardBeat_snapsEveryPart() throws {
        var part = Part<BeatTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: BeatTime(0.49), duration: 1, pitch: .c4)

        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))

        try work.quantize(to: [1])

        #expect(work.beatTimeRange?.lowerBound == 0)
    }

    @Test
    func quantize_wholeWork_wrongTimeBasisThrows() {
        var work = Work(content: .standardWall([], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .beat)) {
            try work.quantize(to: [1])
        }
    }
}
