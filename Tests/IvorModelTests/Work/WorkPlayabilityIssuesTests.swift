// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// `Work.playabilityIssues(context:)` and `Work.playsPedalHarp(_:)`. Pitches are concert: a
// clarinet in B♭ sounds D3–B♭6 (see `PlayabilityFixture`).
struct WorkPlayabilityIssuesTests {
}

// MARK: -

extension WorkPlayabilityIssuesTests {
    @Test
    func absoluteWork_toleranceIsHalfASemitone() throws {
        let top = 4_186.009 // C8, the piano's top
        var part = Part<ScoreTime, Frequency>(name: "Piano")

        for (index, cents) in [40.0, 60.0].enumerated() {
            try part.strands[0].noteTable.insert(attack: scoreTime(Number(index)),
                                                 duration: 1,
                                                 pitch: #require(Frequency(numberValue: Number(floatLiteral: top * pow(2, cents / 1_200)))))
        }

        let work = PlayabilityFixture.work(.absoluteScore([part], TempoMap(), MeterTable(), KeyTable()),
                                           defaultInstrumentID: PlayabilityFixture.piano)
        let issues = try work.playabilityIssues()

        #expect(issues.map(\.time) == [.score(scoreTime(1))])
        #expect(issues.map(\.kind) == [.outsidePossibleRange])
        #expect(issues.map(\.side) == [.above])
    }

    @Test
    func contextWithoutTuningSystem_skipsStandardWork() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C♯3")])

        #expect(try PlayabilityFixture.issues([part], context: Work.ConvertContext()).isEmpty)
    }

    @Test
    func defaultInstrument_playsTheGap() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "A1"), WrittenNote(2, 1, "A1")])

        part.instrumentTable.insert(time: scoreTime(1),
                                    instrumentID: PlayabilityFixture.piano)

        let issues = try PlayabilityFixture.issues([part])

        // The clarinet can't play the note, and there's no time to change to the piano.
        #expect(issues.map(\.time) == [.score(scoreTime(0)), .score(scoreTime(2))])
        #expect(issues.map(\.instrumentID) == [PlayabilityFixture.clarinet, PlayabilityFixture.piano])
        #expect(issues[0].kind == .outsidePossibleRange)
    }

    @Test
    func glide_endLeavesTheRange() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "D4", endPitch: "C7")])
        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.outsidePossibleRange])
        #expect(issues.map(\.side) == [.above])
    }

    @Test
    func harpNotice_atTheFirstMuffleOrPedalEntry() throws {
        var part = try PlayabilityFixture.part([])

        part.harpPedals.insert(time: scoreTime(3), pedals: HarpPedals.allNatural)
        try part.harpMuffles.insert(time: scoreTime(1), muffle: HarpMuffle(parsing: "all"))

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.time) == [.score(scoreTime(1))])
    }

    @Test
    func harpNotice_noneForAPedalHarpPart() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "D4")],
                                               instrumentID: PlayabilityFixture.harp)

        part.harpPedals.insert(time: 0, pedals: HarpPedals.allNatural)

        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    @Test
    func harpNotice_noneWhenAStrandPlaysThePedalHarp() throws {
        var part = try renderingStrandedPart([[WrittenNote(0, 1, "D4")], [WrittenNote(0, 1, "D3")]])
        var harpTable = InstrumentTable<ScoreTime>()

        harpTable.insert(time: 0, instrumentID: PlayabilityFixture.harp)
        part.modifyStrand(part.strands[1].strandID) { $0.instrumentTable = harpTable }
        part.harpPedals.insert(time: 0, pedals: HarpPedals.allNatural)

        let work = PlayabilityFixture.work(.standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.playsPedalHarp(part.partID))
        #expect(try work.playabilityIssues().isEmpty)
    }

    @Test
    func harpNotice_onAClarinetPart() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "D4")])

        part.harpPedals.insert(time: scoreTime(2), pedals: HarpPedals.allNatural)

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.harpDataWithoutPedalHarp])
        #expect(issues.map(\.severity) == [.notice])
        #expect(issues.map(\.time) == [.score(scoreTime(2))])
        #expect(issues.map(\.noteID) == [nil])
        #expect(issues.map(\.instrumentID) == [nil])
        #expect(issues.map(\.side) == [nil])
    }

    @Test
    func instrumentChange_midPart() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "C2"), WrittenNote(3, 1, "C2")],
                                               instrumentID: PlayabilityFixture.clarinet)

        part.instrumentTable.insert(time: scoreTime(2),
                                    instrumentID: PlayabilityFixture.tuba)

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.time) == [.score(scoreTime(0))])
        #expect(issues.map(\.side) == [.below])
    }

    @Test
    func instrumentWithoutRanges_hasNoIssues() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C0"), WrittenNote(1, 1, "C9")])

        #expect(try PlayabilityFixture.issues([part], defaultInstrumentID: PlayabilityFixture.vanilla).isEmpty)
    }

    @Test
    func keyboardWork_throughANonPianoLayout() throws {
        //
        // Quarter-tone keys: key n sounds 440 × 2^((n − 69) / 24) Hz, so key 119 sounds B♭6, the
        // clarinet's top (above its professional range), and key 121 B6. On a piano, key 119 is
        // B7.
        //
        let frequencies = try (0..<128).map { key in
            try #require(Frequency(numberValue: Number(floatLiteral: 440 * pow(2, Double(key - 69) / 24))))
        }
        let layout = try KeyboardLayout(frequencies: frequencies)
        var part = Part<ScoreTime, NoteNumber>(name: "Keys")

        try part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: #require(NoteNumber(uintValue: 119)))
        try part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: #require(NoteNumber(uintValue: 121)))

        let work = PlayabilityFixture.work(.keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let quarterTone = try work.playabilityIssues(context: .default.keyboardLayout(layout))
        let piano = try work.playabilityIssues()

        #expect(quarterTone.map(\.kind) == [.outsideTargetRange(.professional), .outsidePossibleRange])
        #expect(piano.map(\.kind) == [.outsidePossibleRange, .outsidePossibleRange])
    }

    @Test
    func order_partsThenTimeThenSeverity() throws {
        var first = try renderingStrandedPart([[WrittenNote(1, 1, "A♭6")], [WrittenNote(1, 1, "C♯3")]])

        first.harpPedals.insert(time: scoreTime(1), pedals: HarpPedals.allNatural)
        try first.harpMuffles.insert(time: scoreTime(1), muffle: HarpMuffle(parsing: "all"))

        let second = try PlayabilityFixture.part([WrittenNote(0, 1, "C♯3")])
        let issues = try PlayabilityFixture.issues([first, second])

        #expect(issues.map(\.kind) == [.outsidePossibleRange,
                                       .outsideTargetRange(.professional),
                                       .tooManyNotes(count: 2, limit: 1),
                                       .harpDataWithoutPedalHarp,
                                       .outsidePossibleRange])
        #expect(issues.map(\.partID) == [first.partID, first.partID, first.partID, first.partID, second.partID])
    }

    @Test
    func ornament_trillPartnerLeavesTheRange() throws {
        //
        // A6 is above the professional range (a warning); its trill partner, B6, is above the
        // possible range (an error), which wins, reported at the written note.
        //
        let ornamentation = try ScoreNotes.Ornamentation(ornament: fastTrill())
        let part = try PlayabilityFixture.part([WrittenNote(0, frac(1, 4), "A6", ornamentation)])
        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.outsidePossibleRange])
        #expect(try issues.map(\.noteID) == [harpNoteID("A6", in: part)])
    }

    @Test
    func pedalNotice_eachRunUnderEachInstrument() throws {
        //
        // Clarinet (no pedals) to beat 2, piano from 2 to 4, then the clarinet again: the
        // clarinet's sustain entries at 0 and 1 make one run, the piano's at 2 and 3 end it, and
        // the one at 5 starts another.
        //
        var part = try PlayabilityFixture.part([], instrumentID: PlayabilityFixture.clarinet)

        part.instrumentTable.insert(time: scoreTime(2), instrumentID: PlayabilityFixture.piano)
        part.instrumentTable.insert(time: scoreTime(4), instrumentID: PlayabilityFixture.clarinet)
        part.pedals[.sustain] = PlayabilityFixture.pedalTable(downAt: [0, 2, 5])

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.pedalNotOnInstrument(.sustain), .pedalNotOnInstrument(.sustain)])
        #expect(issues.map(\.time) == [.score(scoreTime(0)), .score(scoreTime(5))])
        #expect(issues.map(\.instrumentID) == [PlayabilityFixture.clarinet, PlayabilityFixture.clarinet])
        #expect(issues.map(\.severity) == [.notice, .notice])
        #expect(issues.map(\.noteID) == [nil, nil])
    }

    @Test
    func pedalNotice_newRunWhenTheInstrumentChanges() throws {
        var part = try PlayabilityFixture.part([], instrumentID: PlayabilityFixture.clarinet)

        part.instrumentTable.insert(time: scoreTime(2), instrumentID: PlayabilityFixture.tuba)
        part.pedals[.legato] = PlayabilityFixture.pedalTable(downAt: [0, 2])

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.time) == [.score(scoreTime(0)), .score(scoreTime(2))])
        #expect(issues.map(\.instrumentID) == [PlayabilityFixture.clarinet, PlayabilityFixture.tuba])
    }

    @Test
    func pedalNotice_noneForThePianosPedals() throws {
        var part = try PlayabilityFixture.part([], instrumentID: PlayabilityFixture.piano)

        for pedal: Pedal in [.sustain, .sostenuto, .soft] {
            part.pedals[pedal] = PlayabilityFixture.pedalTable(downAt: [0])
        }

        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    @Test
    func pedalNotice_noneOnAnUnconstrainedInstrument() throws {
        var part = try PlayabilityFixture.part([])

        for pedal in Pedal.allCases {
            part.pedals[pedal] = PlayabilityFixture.pedalTable(downAt: [0])
        }

        #expect(try PlayabilityFixture.issues([part], defaultInstrumentID: PlayabilityFixture.vanilla).isEmpty)
    }

    @Test
    func pedalNotice_onePerPedalInPedalOrder() throws {
        var part = try PlayabilityFixture.part([], instrumentID: PlayabilityFixture.piano)

        part.pedals[.portamento] = PlayabilityFixture.pedalTable(downAt: [1])
        part.pedals[.legato] = PlayabilityFixture.pedalTable(downAt: [1])
        part.pedals[.sustain] = PlayabilityFixture.pedalTable(downAt: [1])

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.pedalNotOnInstrument(.legato), .pedalNotOnInstrument(.portamento)])
    }

    @Test
    func pedalNotice_wallWork() throws {
        var part = Part<WallTime, Pitch>(name: "Clarinet")
        var table = PedalTable<WallTime>()

        table.insert(time: wallTime(3_000), level: .down)
        part.pedals[.soft] = table

        let work = PlayabilityFixture.work(.standardWall([part], KeyTable()))
        let issues = try work.playabilityIssues()

        #expect(issues.map(\.kind) == [.pedalNotOnInstrument(.soft)])
        #expect(issues.map(\.time) == [.wall(wallTime(3_000))])
    }

    @Test
    func possibleRange_aboveAndBelow() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C♯3"),
                                                WrittenNote(1, 1, "D3"),
                                                WrittenNote(2, 1, "B♭6"),
                                                WrittenNote(3, 1, "B6")])
        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.kind) == [.outsidePossibleRange, .outsideTargetRange(.professional), .outsidePossibleRange])
        #expect(issues.map(\.severity) == [.error, .warning, .error])
        #expect(issues.map(\.side) == [.below, .above, .above])
        #expect(issues.map(\.time) == [.score(scoreTime(0)), .score(scoreTime(2)), .score(scoreTime(3))])
        #expect(issues.map(\.partID) == [part.partID, part.partID, part.partID])
        #expect(issues.map(\.strandID) == Array(repeating: part.strands[0].strandID, count: 3))
        #expect(issues.map(\.instrumentID) == Array(repeating: PlayabilityFixture.clarinet, count: 3))
        #expect(try issues.first?.noteID == harpNoteID("C♯3", in: part))
    }

    @Test
    func rangeGap_tromboneB1() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "B♭1"),
                                                WrittenNote(1, 1, "B1"),
                                                WrittenNote(2, 1, "C2")],
                                               instrumentID: PlayabilityFixture.trombone)
        let issues = try PlayabilityFixture.issues([part])

        // B♭1 and C2 are possible, but below the professional range, from E2.
        #expect(issues.map(\.kind) == [.outsideTargetRange(.professional),
                                       .outsidePossibleRange,
                                       .outsideTargetRange(.professional)])
        #expect(issues.map(\.side) == [.below, .below, .below])

        let amateur = try PlayabilityFixture.issues([part], defaultInstrumentID: PlayabilityFixture.trombone, targetGrade: .amateur)

        #expect(amateur.count == 3)
    }

    @Test
    func strandInstrumentTable_replacesThePart() throws {
        var part = try renderingStrandedPart([[WrittenNote(0, 1, "A1")], [WrittenNote(0, 1, "A1")]])
        var pianoTable = InstrumentTable<ScoreTime>()

        pianoTable.insert(time: 0, instrumentID: PlayabilityFixture.piano)
        part.modifyStrand(part.strands[1].strandID) { $0.instrumentTable = pianoTable }

        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.strandID) == [part.strands[0].strandID])
    }

    @Test
    func targetGrade_partOverride() throws {
        let amateur = try PlayabilityFixture.part([WrittenNote(0, 1, "C6")], targetGrade: .amateur)
        let professional = try PlayabilityFixture.part([WrittenNote(0, 1, "C6")])

        let issues = try PlayabilityFixture.issues([amateur, professional])

        #expect(issues.map(\.kind) == [.outsideTargetRange(.amateur)])
        #expect(issues.map(\.partID) == [amateur.partID])

        let workAmateur = try PlayabilityFixture.issues([amateur, professional], targetGrade: .amateur)

        #expect(workAmateur.map(\.partID) == [amateur.partID, professional.partID])

        let overridden = try PlayabilityFixture.part([WrittenNote(0, 1, "C6")], targetGrade: .professional)

        #expect(try PlayabilityFixture.issues([overridden], targetGrade: .amateur).isEmpty)
    }

    @Test
    func transposingInstrument_checksSoundingPitch() throws {
        // The clarinet's written E3 sounds D3.
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "D3"), WrittenNote(1, 1, "C♯3")])
        let issues = try PlayabilityFixture.issues([part])

        #expect(issues.map(\.time) == [.score(scoreTime(1))])
    }

    @Test
    func unknownPart_doesNotPlayAPedalHarp() {
        #expect(!PlayabilityFixture.work(.standardScore([], TempoMap(), MeterTable(), KeyTable())).playsPedalHarp(PartID()))
    }

    @Test
    func wallWork_reportsWallTimes() throws {
        var noteTable = NoteTable<WallTime, Pitch>()

        noteTable.insert(attack: wallTime(500),
                         duration: wallDuration(1_000),
                         pitch: "C♯3")

        let work = PlayabilityFixture.work(.standardWall([Part(name: "Clarinet", noteTable: noteTable)], KeyTable()))
        let issues = try work.playabilityIssues()

        #expect(issues.map(\.time) == [.wall(wallTime(500))])
    }
}
