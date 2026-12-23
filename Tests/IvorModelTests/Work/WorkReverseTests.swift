// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkReverseTests {
}

// MARK: -

extension WorkReverseTests {
    @Test
    func reverse_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeKeyWork(makeKeyTable([(0, 2), (1, -1)]))
        var carried = work
        var left = work

        let range: ClosedRange<ScoreTime> = 0...2

        try carried.reverse(within: range)
        try left.reverse(within: range, applyTo: [.dynamic])

        #expect(carried.scoreKeyTable?.map(\.key) == [key(-1), key(2), key(-1)])
        #expect(carried.scoreKeyTable?.map(\.time) == [0, 1, 2])
        #expect(try left.scoreKeyTable == makeKeyTable([(0, 2), (1, -1)]))
    }

    @Test
    func reverse_dropsRampExtrasWhenRampRunsPastRange() throws {
        //
        // A 60→120 ramp from 0 lasting 4 beats, with tempo entries only at 0 and 2, reversed
        // within 0–2: the ramp's start entry moves to 2, but its end, at 4, is outside the range.
        // No ramp extras can describe that, so they're dropped, and the exporter rebuilds the
        // ramp from the map.
        //
        let t60 = Tempo(60)
        let t90 = Tempo(90)
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0,
                        tempo: t60,
                        extras: Extras(elements: [Extra(name: Extra.rampStartTempo.name, values: [.double(60)]),
                                                  Extra(name: Extra.rampEndTempo.name, values: [.double(120)]),
                                                  Extra(name: Extra.rampDuration.name, values: [.double(4)])]))
        tempoMap.insert(scoreTime: 2, tempo: t90)

        var work = Work(content: .standardScore([Part<ScoreTime, Pitch>(name: "Violin")], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: ScoreTime(0)...ScoreTime(2))

        let entries = Array(work.tempoMap ?? TempoMap())

        #expect(entries.map(\.scoreTime) == [0, 2])
        #expect(entries.allSatisfy { extraValues(.rampStartTempo, in: $0.extras) == nil })
        #expect(entries.allSatisfy { extraValues(.rampEndTempo, in: $0.extras) == nil })
        #expect(entries.allSatisfy { extraValues(.rampDuration, in: $0.extras) == nil })
    }

    @Test
    func reverse_keepsWorkExtrasInScoreWork() throws {
        //
        // `midiTimeCode` describes the whole file, so it lives on the work, where reversing the
        // tempo map can't move it away from beat zero.
        //
        let t60 = Tempo(60)
        let t120 = Tempo(120)
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: t60)
        tempoMap.insert(scoreTime: 4, tempo: t120)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()),
                        extras: makeTimeCodeExtras())

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        #expect(work.extras == makeTimeCodeExtras())
    }

    @Test
    func reverse_keepsWorkExtrasInWallWork() throws {
        //
        // `midiTimeCode` describes the whole file, so it lives on the work, where reversing an
        // instrument table can't move it away from time zero.
        //
        let flute = instrumentID("Flute")
        let piccolo = instrumentID("Piccolo")
        var part = Part<WallTime, Pitch>(name: "Flute")

        part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)
        part.instrumentTable.insert(time: 0, instrumentID: flute)
        part.instrumentTable.insert(time: 2, instrumentID: piccolo)

        var work = Work(content: .standardWall([part], KeyTable()),
                        extras: makeTimeCodeExtras(),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        try work.reverse(within: nil as ClosedRange<WallTime>?)

        #expect(work.extras == makeTimeCodeExtras())
    }

    @Test
    func reverse_leadingRestMovesToEnd() throws {
        //
        // A beat of rest, then notes from 1 to 3; mf at 0 crescendos to f at 2. The default
        // range covers every layer that moves, 0...3, so the whole timeline is mirrored: the
        // notes land at 0–2 with the rest after them, and the dynamics become f at 1 and mf at 3,
        // a diminuendo.
        //
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        part.dynamicMap.insert(time: 0, dynamic: .mf)
        part.dynamicMap.insert(time: 2, dynamic: .f)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        let reversed = try #require(work.part(part.partID, as: Part<ScoreTime, Pitch>.self))

        #expect(reversed.timeRange == 0...2)
        #expect(reversed.dynamicMap.map(\.time) == [1, 3])
        #expect(reversed.dynamicMap.map(\.dynamic) == [.f, .mf])
        #expect(work.tempoMap?.map(\.scoreTime) == [3])
    }

    @Test
    func reverse_lockedWork_throwsAndLeavesWorkUnchanged() {
        var (work, partID) = makeLockedWorkSB()
        let scoreTimeRange = work.scoreTimeRange

        #expect(throws: Work.Error.workIsLocked) {
            try work.reverse(within: nil as ClosedRange<ScoreTime>?, scope: Work.Scope(parts: [partID]))
        }

        #expect(throws: Work.Error.workIsLocked) {
            try work.reverse(within: nil as ClosedRange<ScoreTime>?)
        }

        #expect(work.scoreTimeRange == scoreTimeRange)
        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func reverse_mapEntryBeforeFirstNote_doesNotThrow() throws {
        //
        // The work opens with a beat of rest: the tempo (and the part's dynamic) is set at 0,
        // the first note attacks at 1. Reversing the whole work must not reject the map
        // entries that lie outside the notes' own span.
        //
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        part.dynamicMap.insert(time: 0, dynamic: .mf)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)
    }

    @Test
    func reverse_movesRampExtrasToNewRampStart() throws {
        //
        // The JohnnySonic ramp extras sit on the entry where the ramp starts, and the exporter
        // trusts them over the map. A 60→120 ramp over 0–4, reversed, is a 120→60 ramp that
        // still starts at 0: the extras must stay at 0 with start and end swapped.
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

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        let entries = Array(work.tempoMap ?? TempoMap())

        #expect(entries.map(\.scoreTime) == [0, 4])
        #expect(extraValues(.rampStartTempo, in: entries.first?.extras) == [.double(120)])
        #expect(extraValues(.rampEndTempo, in: entries.first?.extras) == [.double(60)])
        #expect(extraValues(.rampDuration, in: entries.first?.extras) == [.double(4)])
        #expect(extraValues(.rampStartTempo, in: entries.last?.extras) == nil)
    }

    @Test
    func reverse_movesRampExtrasToNewRampStart_insertsEntry() throws {
        //
        // A 60→120 ramp over 0–3, then 120 from 4, reversed within 0–4, is a 120→60 ramp over
        // 1–4. No entry lands at 1, so one is inserted there, holding the tempo already in
        // effect, to carry the extras.
        //
        let t60 = Tempo(60)
        let t120 = Tempo(120)
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0,
                        tempo: t60,
                        extras: Extras(elements: [Extra(name: Extra.rampStartTempo.name, values: [.double(60)]),
                                                  Extra(name: Extra.rampEndTempo.name, values: [.double(120)]),
                                                  Extra(name: Extra.rampDuration.name, values: [.double(3)])]))
        tempoMap.insert(scoreTime: 4, tempo: t120)

        var work = Work(content: .standardScore([Part<ScoreTime, Pitch>(name: "Violin")], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: ScoreTime(0)...ScoreTime(4))

        let entries = Array(work.tempoMap ?? TempoMap())
        let inserted = entries.first { $0.scoreTime == 1 }

        #expect(entries.map(\.scoreTime) == [0, 1, 4])
        #expect(inserted?.tempo == work.tempoMap?[ScoreTime(1)])
        #expect(extraValues(.rampStartTempo, in: inserted?.extras) == [.double(120)])
        #expect(extraValues(.rampEndTempo, in: inserted?.extras) == [.double(60)])
        #expect(extraValues(.rampDuration, in: inserted?.extras) == [.double(3)])
        #expect(entries.filter { extraValues(.rampDuration, in: $0.extras) != nil }.count == 1)
    }

    @Test
    func reverse_movesTempoTextToSectionStart() throws {
        //
        // `tempoText` labels the section that starts at its entry. Andante (60) for 0–4 then
        // Allegro (120) for 4–8, reversed, is Allegro for 0–4 then Andante for 4–8, so each
        // label must move to its section's new start. The ABC exporter writes the label at
        // beat zero into the header.
        //
        let t60 = Tempo(60)
        let t120 = Tempo(120)
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 8, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0,
                        tempo: t60,
                        extras: Extras(elements: [Extra(name: Extra.tempoText.name, values: [.string("Andante")])]))
        tempoMap.insert(scoreTime: 4, tempo: t60)
        tempoMap.insert(scoreTime: 4,
                        tempo: t120,
                        extras: Extras(elements: [Extra(name: Extra.tempoText.name, values: [.string("Allegro")])]))
        tempoMap.insert(scoreTime: 8, tempo: t120)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        let labels = (work.tempoMap ?? TempoMap()).compactMap { entry in
            extraValues(.tempoText, in: entry.extras).map { (entry.scoreTime, entry.tempo, $0) }
        }

        #expect(labels.count == 2)
        #expect(labels.first?.0 == 0)
        #expect(labels.first?.1 == t120)
        #expect(labels.first?.2 == [.string("Allegro")])
        #expect(labels.last?.0 == 4)
        #expect(labels.last?.1 == t60)
        #expect(labels.last?.2 == [.string("Andante")])
    }

    @Test
    func reverse_movesTempoTextToSectionStart_insertsEntryAtRangeStart() throws {
        //
        // Allegro (120) labels 4–8 and nothing sits at 8, so once reversed its section starts
        // at 0, where there's no entry either. One is inserted there holding the tempo the map
        // already reads at 0, so playback doesn't change.
        //
        let t60 = Tempo(60)
        let t120 = Tempo(120)
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 8, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: t60)
        tempoMap.insert(scoreTime: 4, tempo: t60)
        tempoMap.insert(scoreTime: 4,
                        tempo: t120,
                        extras: Extras(elements: [Extra(name: Extra.tempoText.name, values: [.string("Allegro")])]))

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        let reversed = try #require(work.tempoMap)
        let labeled = reversed.filter { extraValues(.tempoText, in: $0.extras) != nil }

        #expect(reversed.map(\.scoreTime) == [0, 4, 4, 8])
        #expect(labeled.map(\.scoreTime) == [0])
        #expect(labeled.first?.tempo == t120)
        #expect(reversed[2] == t120)
        #expect(reversed[6] == t60)
    }

    @Test
    func reverse_movesTempoTextToSectionStart_spansUnlabeledChanges() throws {
        //
        // A label holds until the next label, across unlabeled changes. Allegro labels 0–8
        // (120, then an unlabeled step to 100 at 4) and Andante labels 8–12 (60). Reversed,
        // Andante labels 0–4 and Allegro 4–12, still covering both of its tempos.
        //
        let t60 = Tempo(60)
        let t100 = Tempo(100)
        let t120 = Tempo(120)
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 12, pitch: .c4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0,
                        tempo: t120,
                        extras: Extras(elements: [Extra(name: Extra.tempoText.name, values: [.string("Allegro")])]))
        tempoMap.insert(scoreTime: 4, tempo: t120)
        tempoMap.insert(scoreTime: 4, tempo: t100)
        tempoMap.insert(scoreTime: 8, tempo: t100)
        tempoMap.insert(scoreTime: 8,
                        tempo: t60,
                        extras: Extras(elements: [Extra(name: Extra.tempoText.name, values: [.string("Andante")])]))
        tempoMap.insert(scoreTime: 12, tempo: t60)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        let labels = (work.tempoMap ?? TempoMap()).compactMap { entry in
            extraValues(.tempoText, in: entry.extras).map { (entry.scoreTime, entry.tempo, $0) }
        }

        #expect(labels.count == 2)
        #expect(labels.first?.0 == 0)
        #expect(labels.first?.1 == t60)
        #expect(labels.first?.2 == [.string("Andante")])
        #expect(labels.last?.0 == 4)
        #expect(labels.last?.1 == t100)
        #expect(labels.last?.2 == [.string("Allegro")])
    }

    @Test
    func reverse_noteScope_mirrorsWithinTheNotesExtent() throws {
        var work = ScopeFixture.work()
        let piano = ScopeFixture.piano(work)
        let noteIDs = piano.strands[0].noteTable.map(\.noteID)

        try work.reverse(within: nil as ClosedRange<ScoreTime>?, scope: Work.Scope(notes: noteIDs))

        #expect(ScopeFixture.piano(work).strands[0].noteTable.map(\.startPitch) == [.g4, .e4])
        #expect(ScopeFixture.piano(work).strands[0].noteTable.map(\.attack) == [0, 1].map(scoreTime))
    }

    @Test
    func reverse_partialSelection_carriesTempoMapOnlyWhenOptedIn() throws {
        var violin = Part<ScoreTime, Pitch>(name: "Violin")
        var cello = Part<ScoreTime, Pitch>(name: "Cello")

        violin.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        violin.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)
        cello.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .g4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([violin, cello], tempoMap, MeterTable(), KeyTable()))
        var optedIn = work

        try work.reverse(within: nil as ClosedRange<ScoreTime>?,
                         scope: Work.Scope(parts: [violin.partID]))
        try optedIn.reverse(within: nil as ClosedRange<ScoreTime>?,
                            alsoCarry: .tempo,
                            scope: Work.Scope(parts: [violin.partID]))

        //
        // The tempo map is the whole work's, so reversing one part leaves it, unless it's opted
        // in: then it's reversed within the targeted part's range (0...3). Either way, the
        // untargeted part is left alone.
        //
        #expect(work.tempoMap?.map(\.scoreTime) == [0, 2])
        #expect(optedIn.tempoMap?.map(\.scoreTime) == [1, 3])
        #expect(work.part(cello.partID, as: Part<ScoreTime, Pitch>.self)?.timeRange == 5...6)
    }

    @Test
    func reverse_wallTime_carriesKeysOnlyWithKeyTarget() throws {
        let work = try makeWallKeyWork(makeWallKeyTable([(0, 2), (1_000, -1)]))
        var carried = work
        var left = work

        let range = wallTime(0)...wallTime(2_000)

        try carried.reverse(within: range)
        try left.reverse(within: range, applyTo: [.dynamic])

        #expect(carried.wallKeyTable?.map(\.key) == [key(-1), key(2), key(-1)])
        #expect(carried.wallKeyTable?.map(\.time) == [wallTime(0), wallTime(1_000), wallTime(2_000)])
        #expect(try left.wallKeyTable == makeWallKeyTable([(0, 2), (1_000, -1)]))
    }

    @Test
    func reverse_wholeWorkScore_applyToWithoutTempo_leavesTempoMapUntouched() throws {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?,
                         applyTo: [.dynamic, .instrument, .pan])

        #expect(work.tempoMap?.map(\.scoreTime) == [0, 2])
    }

    @Test
    func reverse_wholeWorkScore_mirrorsEveryPartAndTempoMap() throws {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .e4)

        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var work = Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))

        try work.reverse(within: nil as ClosedRange<ScoreTime>?)

        let tempoTimes = work.tempoMap?.map(\.scoreTime) ?? []

        //
        // The part spans 0...3 (a note at 0 of duration 1, and one at 2 of duration 1), so the
        // aggregate score-time range the tempo map is reversed within is 0...3, not 0...2 — the
        // tempo entries at 0 and 2 mirror to 3 and 1 respectively:
        //
        #expect(tempoTimes.sorted() == [1, 3])
    }

    @Test
    func reverse_withMeter_reversesTable() throws {
        //
        // Bars of 3/4 then 2/4, with the music ending 1/4 into the 2/4 bar, reverse to a 2/4
        // pickup of 1/4, then 3/4 from 1/4.
        //
        let meterTable = try makeMeterTable([(0, "3/4"), (frac(3, 4), "2/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(1, 2), frac(3, 4)])
        var expected = meterTable

        expected.reverse(within: .zero...scoreTime(1))

        try work.reverse(within: .zero...scoreTime(1))

        #expect(work.meterTable == expected)
        #expect(work.meterTable?.first?.meter == meter("2/4"))
        #expect(work.meterTable?.pickup == .quarter)
        #expect(work.meterTable?.meter(at: scoreTime(frac(1, 4))) == meter("3/4"))
    }

    @Test
    func reverse_withoutMeter_keepsTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4"), (frac(3, 4), "2/4")])
        var work = try makeMeterWork(meterTable: meterTable,
                                     notes: [0, frac(3, 4)])

        try work.reverse(within: .zero...scoreTime(1), applyTo: [.tempo])

        #expect(work.meterTable == meterTable)
    }

    @Test
    func reverse_wrongTimeBasisThrows() {
        var scoreWork = Work(content: .empty(timeBasis: .score, pitchNotation: .standard))
        var wallWork = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try wallWork.reverse(within: nil as ClosedRange<ScoreTime>?)
        }

        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try scoreWork.reverse(within: nil as ClosedRange<WallTime>?)
        }
    }
}
