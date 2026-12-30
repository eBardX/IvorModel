// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// The pedaler, at ♩ = 60 with no meter unless a test gives one. Times are in whole notes.
struct WorkPedalHarpPartTests {
}

// MARK: -

extension WorkPedalHarpPartTests {
    @Test
    func addingMuffles_beyondOneHand_mufflesWhatFits() throws {
        //
        // F2, F4 and F5 all ring at the change: one hand reaches the wire string alone, or F4 and F5.
        // Pedaling again adds nothing more, since a second muffle there would be for the same hand.
        //
        var work = try harpWork([WrittenNote(0, frac(1, 4), .f2),
                                 WrittenNote(0, frac(1, 4), .f4),
                                 WrittenNote(0, frac(1, 4), .f5),
                                 WrittenNote(frac(3, 8), frac(1, 4), "F♯6")])
        let partID = work.partIDs[0]

        for _ in 0..<2 {
            try work.pedalHarpPart(partID, addingMuffles: true)

            let part = try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self))

            #expect(part.harpMuffles.map(\.muffle) == [.strings([HarpString(.f2)])])
            #expect(try harpIssueKinds(work) == [.gutStringRinging])
        }
    }

    @Test
    func addingMuffles_dampsTheStringsStillRingingAtTheChange() throws {
        //
        // F2 (wire) and F3 (gut) both still ring when F moves for the F♯5 at 1/2 (2 s later).
        //
        var work = try harpWork([WrittenNote(0, frac(1, 4), .f2),
                                 WrittenNote(0, frac(1, 4), .f3),
                                 WrittenNote(frac(1, 2), frac(1, 4), "F♯5")])
        let partID = work.partIDs[0]

        try work.pedalHarpPart(partID, addingMuffles: true)

        let part = try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self))

        #expect(part.harpMuffles.map(\.time) == [scoreTime(frac(1, 2))])
        #expect(part.harpMuffles.map(\.muffle) == [.strings([HarpString(.f2), HarpString(.f3)])])
        #expect(try harpIssueKinds(work).isEmpty)
    }

    @Test
    func addingMuffles_fromATime_leavesEarlierChangesAlone() throws {
        //
        // C moves by 1/2 under a ringing C4, and F by 2 under a ringing F4; pedaling from 2 muffles
        // only the F4.
        //
        var work = try harpWork([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 2), frac(1, 4), "C♯5"),
                                 WrittenNote(frac(13, 8), frac(1, 4), .f4),
                                 WrittenNote(2, frac(1, 4), "F♯5")])
        let partID = work.partIDs[0]

        try work.pedalHarpPart(partID)
        try work.pedalHarpPart(partID, from: .score(scoreTime(2)), addingMuffles: true)

        let part = try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self))

        #expect(part.harpMuffles.map(\.time) == [scoreTime(2)])
        #expect(part.harpMuffles.map(\.muffle) == [.strings([HarpString(.f4)])])
        #expect(try harpIssueKinds(work) == [.gutStringRinging])
    }

    @Test
    func addingMuffles_nothingRinging_addsNone() throws {
        var work = try harpWork([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(2, frac(1, 4), "C♯4")])
        let partID = work.partIDs[0]

        try work.pedalHarpPart(partID, addingMuffles: true)

        #expect(try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self)).harpMuffles.isEmpty)
    }

    @Test
    func adjacentPair_isSplitWhenThereIsTime() throws {
        //
        // C and B are adjacent on the left foot; C♯ is needed at 4 and B♭ at 8, so the two moves
        // can fall apart, each under its own note.
        //
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .c4),
                                         WrittenNote(frac(1, 4), frac(1, 4), .b4),
                                         WrittenNote(4, frac(1, 4), "C♯4"),
                                         WrittenNote(8, frac(1, 4), "B♭4")])

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(4), scoreTime(8)])
        #expect(try harpIssueKinds(table.work).isEmpty)
    }

    @Test
    func allowingRespelling_alternation_usesAnotherString() throws {
        //
        // F and F♯ in quick alternation: with F♯ as G♭, F and G each stay put.
        //
        let work = try respelledHarpWork((0..<8).map { WrittenNote(frac($0, 8), frac(1, 8), $0.isMultiple(of: 2) ? .f4 : "F♯4") })

        #expect(try standardScorePitches(of: work) == (0..<8).map { $0.isMultiple(of: 2) ? .f4 : "G♭4" })
        #expect(try firstScorePart(of: work).harpPedals.count == 1)
        #expect(try harpIssueKinds(work).isEmpty)
    }

    @Test
    func allowingRespelling_doubleAccidental_becomesPlayable() throws {
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), "F𝄪4")])

        #expect(try standardScorePitches(of: work) == [.g4])
        #expect(try harpIssueKinds(work).isEmpty)
    }

    @Test
    func allowingRespelling_from_leavesEarlierNotesAlone() throws {
        let notes = (0..<8).map { WrittenNote(frac($0, 8), frac(1, 8), $0.isMultiple(of: 2) ? .f4 : "F♯4") }
        let work = try respelledHarpWork(notes, from: frac(1, 2))

        #expect(try standardScorePitches(of: work).prefix(4) == [.f4, "F♯4", .f4, "F♯4"])
        #expect(try standardScorePitches(of: work).suffix(4) == [.f4, "G♭4", .f4, "G♭4"])
    }

    @Test
    func allowingRespelling_glide_betweenTwoPositions_becomesPlayable() throws {
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), .c4, endPitch: "C♯4")])
        let note = try #require(firstScorePart(of: work).strands[0].noteTable.first)

        #expect(try harpIssueKinds(work).isEmpty)
        #expect(note.startPitch.letter != note.endPitch.letter)
    }

    @Test
    func allowingRespelling_graceNotes_areRespelled() throws {
        //
        // The grace F♯ would take the F pedal from the F it leads to and back.
        //
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), .f4),
                                          WrittenNote(frac(1, 4), frac(1, 4), .f4, slashedGrace("F♯4"))])
        let note = try #require(firstScorePart(of: work).strands[0].noteTable.last)

        #expect(try harpIssueKinds(work).isEmpty)
        #expect(note.startPitch == .f4)
        #expect(note.ornamentation?.pitches == ["G♭4"])
    }

    @Test
    func allowingRespelling_keepsEverythingButTheSpelling() throws {
        let notes = (0..<8).map { WrittenNote(frac($0, 8), frac(1, 8), $0.isMultiple(of: 2) ? .f4 : "F♯4", extras: HarpPedalFixture.extras) }
        let original = try harpWork(notes)
        var work = original

        try work.pedalHarpPart(work.partIDs[0], allowingRespelling: true)

        let old = try firstScorePart(of: original).strands[0].noteTable
        let new = try firstScorePart(of: work).strands[0].noteTable
        let converter = StandardToKeyboardPitchConverter()

        #expect(old.map(\.startPitch) != new.map(\.startPitch))
        #expect(old.map(\.noteID) == new.map(\.noteID))
        #expect(old.map(\.attack) == new.map(\.attack))
        #expect(old.map(\.duration) == new.map(\.duration))
        #expect(old.map(\.extras) == new.map(\.extras))
        #expect(converter.convert(old.map(\.startPitch)) == converter.convert(new.map(\.startPitch)))
    }

    @Test
    func allowingRespelling_notAllowed_leavesTheNotesAlone() throws {
        var work = try harpWork([WrittenNote(0, frac(1, 8), .f4), WrittenNote(frac(1, 8), frac(1, 8), "F♯4")])

        try work.pedalHarpPart(work.partIDs[0])

        #expect(try standardScorePitches(of: work) == [.f4, "F♯4"])
    }

    @Test
    func allowingRespelling_nothingToGain_changesNoSpelling() throws {
        let written: [Pitch] = [.c4, "D♯4", .f4, .b4]
        let work = try respelledHarpWork(written.enumerated().map { WrittenNote(Number($0.offset), frac(1, 4), $0.element) })

        #expect(try standardScorePitches(of: work) == written)
    }

    @Test
    func allowingRespelling_partnerLeftToARule_keepsTheNotesSpelling() throws {
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), .f4),
                                          WrittenNote(frac(1, 4), frac(1, 4), "F♯4", trillOrnamentation(written: nil)),
                                          WrittenNote(frac(1, 2), frac(1, 4), .f4)])

        #expect(try standardScorePitches(of: work)[1] == "F♯4")
    }

    @Test
    func allowingRespelling_run_isRespelledWhole() throws {
        //
        // Two C♯s between Cs: C moves and moves back unless both become D♭.
        //
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), .c4),
                                          WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                          WrittenNote(frac(1, 2), frac(1, 4), "C♯5"),
                                          WrittenNote(frac(3, 4), frac(1, 4), .c4)])

        #expect(try standardScorePitches(of: work) == [.c4, "D♭4", "D♭5", .c4])
        #expect(try firstScorePart(of: work).harpPedals.count == 1)
    }

    @Test
    func allowingRespelling_twoStringsPlayedTogether_dontBecomeOne() throws {
        //
        // E♯ and F at once, on two strings, with an E right after: E♯ as F would save the move, but
        // take the F's string.
        //
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), "E♯4"),
                                          WrittenNote(0, frac(1, 4), .f4),
                                          WrittenNote(frac(1, 4), frac(1, 4), .e4)])

        #expect(try Set(standardScorePitches(of: work).prefix(2)).count == 2)
    }

    @Test
    func allowingRespelling_wallTimeWork_isRespelled() throws {
        var notes = NoteTable<WallTime, Pitch>()

        for index in UInt(0)..<4 {
            notes.insert(attack: wallTime(500 * index), duration: wallDuration(500), pitch: index.isMultiple(of: 2) ? .f4 : "F♯4")
        }

        var work = Work(content: .standardWall([Part(name: "Harp", noteTable: notes)], KeyTable()))

        try work.pedalHarpPart(work.partIDs[0], allowingRespelling: true)

        let part = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self))

        #expect(part.strands[0].noteTable.map(\.startPitch) == [.f4, "G♭4", .f4, "G♭4"])
        #expect(part.harpPedals.count == 1)
    }

    @Test
    func allowingRespelling_writtenPartner_isWeighedWithItsNote() throws {
        //
        // F♯ trilled with G, between two Fs. As G♭ and G, the trill would need the G pedal in two
        // positions, so the F♯ stays.
        //
        let work = try respelledHarpWork([WrittenNote(0, frac(1, 4), .f4),
                                          WrittenNote(frac(1, 4), frac(1, 4), "F♯4", trillOrnamentation(written: .g4)),
                                          WrittenNote(frac(1, 2), frac(1, 4), .f4)])
        let trilled = try #require(firstScorePart(of: work).strands[0].noteTable.first { $0.ornamentation != nil })

        #expect(trilled.startPitch == "F♯4")
        #expect(trilled.ornamentation?.pitches == [.g4])
        #expect(try !harpIssueKinds(work).contains(.uncoveredNote))
    }

    @Test
    func chromaticRun_coversEveryNote() throws {
        let pitches: [Pitch] = [.c4, "C♯4", .d4, "D♯4", .e4, .f4, "F♯4", .g4]
        let table = try pedaledHarpPart(pitches.enumerated().map { WrittenNote(frac($0.offset, 8), frac(1, 8), $0.element) })

        #expect(try !harpIssueKinds(table.work).contains(.uncoveredNote))
    }

    @Test
    func deterministic_theSameInputGivesTheSameTable() throws {
        let notes = [WrittenNote(0, frac(1, 4), .c4),
                     WrittenNote(1, frac(1, 4), "C♯4"),
                     WrittenNote(frac(5, 4), frac(1, 4), "F♯4"),
                     WrittenNote(2, frac(1, 4), .f4)]

        let first = try pedaledHarpPart(notes).harpPedals
        let second = try pedaledHarpPart(notes).harpPedals

        #expect(first == second)
    }

    @Test
    func diatonicInOneKey_onlyTheStartingSetting() throws {
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .g4),
                                         WrittenNote(frac(1, 4), frac(1, 4), "F♯4"),
                                         WrittenNote(frac(1, 2), frac(1, 4), .d4)],
                                        fifths: 1)
        let key = try #require(Key.diatonic(fifths: 1, mode: .major))

        #expect(table.map(\.pedals) == [HarpPedals(key: key)])
    }

    @Test
    func firstNote_setsItsLetterFreely() throws {
        //
        // In G major the F pedal starts sharp, but the first F is natural: the harpist sets it so
        // before playing, with no change.
        //
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .f4)],
                                        fifths: 1)

        #expect(table.count == 1)
        #expect(table.first?.pedals[letter: .f] == .natural)
    }

    @Test
    func from_aMoveOnTheFootOfAKeptChangeFollowsIt() throws {
        //
        // The kept F♯ change at 1 is the right foot's last before 2, so the G♯ move at 3 is timed
        // against it: 8 s later, with nothing to report.
        //
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .f4),
                                         WrittenNote(1, frac(1, 4), "F♯4"),
                                         WrittenNote(3, frac(1, 4), "G♯4")],
                                        entries: [(0, ""), (1, "F♯")],
                                        from: 2)

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(1), scoreTime(3)])
        #expect(table.harpPedals.last?.pedals[letter: .f] == .sharp)
        #expect(table.harpPedals.last?.pedals[letter: .g] == .sharp)
        #expect(try harpIssueKinds(table.work).isEmpty)
    }

    @Test
    func from_keepsTheEntriesBefore() throws {
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .f4),
                                         WrittenNote(1, frac(1, 4), "F♯4"),
                                         WrittenNote(3, frac(1, 4), "C♯4")],
                                        entries: [(0, ""), (1, "F♯"), (2, "B♭")],
                                        from: 2)

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(1), scoreTime(3)])
        let cSharp = try HarpPedalFixture.fSharp.applying(HarpPedals.Changes(parsing: "C♯"))

        #expect(table.map(\.pedals) == [.allNatural, HarpPedalFixture.fSharp, cSharp])
    }

    @Test
    func from_withNoEntryBefore_pedalsTheWholePart() throws {
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), "C♯4")],
                                        entries: [(1, "B♭")],
                                        from: 1)

        #expect(table.map(\.time) == [scoreTime(0)])
        #expect(table.first?.pedals[letter: .c] == .sharp)
    }

    @Test
    func graceBeforeTheBeat_movesBeforeTheGraceNote() throws {
        //
        // The grace C♯ takes its time from the end of F4, before the beat at 1/2, so C moves at
        // F4's attack, after C4 is done with C♮.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 4), frac(1, 4), .f4),
                                 WrittenNote(frac(1, 2), frac(1, 2), .d4, slashedGrace("C♯4"))],
                                entries: [(0, "")])
        var work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                        interpretationRules: InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat)))

        try work.pedalHarpPart(part.partID)

        let table = try #require(work.part(part.partID, as: Part<ScoreTime, Pitch>.self)).harpPedals

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(frac(1, 4))])
        #expect(table.map { $0.pedals[letter: .c] } == [.natural, .sharp])
        //
        // Only the C4, a second before, still rings when C moves: a muffle's business.
        //
        #expect(try work.harpPedalIssues(partID: part.partID).map(\.kind) == [.gutStringRinging])
    }

    @Test
    func keyboardWork_throws() {
        var work = Work(content: .keyboardScore([Part(name: "K")], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.pedalHarpPart(work.partIDs[0])
        }
    }

    @Test
    func lockedWork_throws() throws {
        var work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.pedalHarpPart(work.partIDs[0])
        }
    }

    @Test
    func meterTable_movesStillFallUnderTheNotesThatNeedThem() throws {
        //
        // In 4/4, the C♯ note's beat (a downbeat) and the D note's (beat 2) score as strong
        // times, but no candidate is strong enough to pull the move away from its note.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(5, 4), frac(1, 8), .d4),
                                 WrittenNote(2, frac(1, 4), "C♯4")],
                                entries: [(0, "")])
        var work = try Work(content: .standardScore([part],
                                                    TempoMap(defaultTempo: Tempo(60)),
                                                    makeMeterTable([(0, "4/4")]),
                                                    KeyTable()))

        try work.pedalHarpPart(work.partIDs[0])

        let table = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)).harpPedals

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(2)])
        #expect(table.last?.pedals[letter: .c] == .sharp)
    }

    @Test(arguments: [(["3/8", "1/4", "1/4"], frac(3, 8)),
                      (["1/4", "1/4", "3/8"], frac(3, 16))])
    func meterTable_pulseSetByHand_drawsTheEarlierOfTwoMoves(pulse: [String],
                                                             expected: Number) throws {
        //
        // C♯ and D♯ at 9/8 are both for the left foot, so one move has to come early. In a 7/8 felt as
        // 3+2+2, it falls on the second beat, under the G; in one felt as 2+2+3, no beat falls there.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 16), .c5),
                                 WrittenNote(0, frac(1, 16), "D5"),
                                 WrittenNote(frac(1, 8), frac(1, 16), "F5"),
                                 WrittenNote(frac(3, 8), frac(1, 16), "G5"),
                                 WrittenNote(frac(9, 8), frac(1, 16), "C♯5"),
                                 WrittenNote(frac(9, 8), frac(1, 16), "D♯5")],
                                entries: [(0, "")])
        var meterTable = MeterTable()

        try meterTable.insert(scoreTime: .zero,
                              meter: #require(Meter(plain: "7/8")),
                              customPulse: pulse.compactMap { ScoreDuration(plain: $0) })

        var work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), meterTable, KeyTable()))

        try work.pedalHarpPart(part.partID)

        let table = try #require(work.part(part.partID, as: Part<ScoreTime, Pitch>.self)).harpPedals

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(expected), scoreTime(frac(9, 8))])
    }

    @Test
    func modulation_movesUnderTheFirstNoteThatNeedsIt() throws {
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .c4),
                                         WrittenNote(1, frac(1, 4), .d4),
                                         WrittenNote(2, frac(1, 4), "C♯4")])

        #expect(table.map(\.time) == [scoreTime(0), scoreTime(2)])
        #expect(try table.map(\.pedals) == [.allNatural, HarpPedals.allNatural.applying(HarpPedals.Changes(parsing: "C♯"))])
    }

    @Test
    func muffle_clearsTheWireStringAndIsKept() throws {
        //
        // An F2 wire string at 0, then F♯4 at 1 (4 s later): the F♯ move can't escape the ringing
        // F2, unless a muffle damps it first.
        //
        let notes = [WrittenNote(0, frac(1, 4), .f2), WrittenNote(1, frac(1, 4), "F♯4")]
        var plain = try harpWork(notes)
        var muffled = plain
        let partID = plain.partIDs[0]

        _ = try muffled.modifyPart(partID, as: Part<ScoreTime, Pitch>.self) {
            $0.harpMuffles.insert(time: scoreTime(frac(1, 2)), muffle: .bassWire)
        }

        try plain.pedalHarpPart(partID)
        try muffled.pedalHarpPart(partID)

        #expect(try harpIssueKinds(plain) == [.wireStringRinging])
        #expect(try harpIssueKinds(muffled).isEmpty)
        #expect(try #require(muffled.part(partID, as: Part<ScoreTime, Pitch>.self)).harpMuffles.map(\.muffle) == [.bassWire])
    }

    @Test
    func partWithNoHarpPedals_becomesAHarpPart() throws {
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), "B♭4")],
                                        entries: [])

        #expect(table.map(\.time) == [scoreTime(0)])
        #expect(table.first?.pedals[letter: .b] == .flat)
    }

    @Test
    func threePedalsAtOnce_leavesANoteUncovered() throws {
        //
        // C, D and E all change at 1/4, with no time before: one foot can't move both C and D, so one
        // of them is left for the checks to report.
        //
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .c4),
                                         WrittenNote(0, frac(1, 4), .d4),
                                         WrittenNote(0, frac(1, 4), .e4),
                                         WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                         WrittenNote(frac(1, 4), frac(1, 4), "D♯4"),
                                         WrittenNote(frac(1, 4), frac(1, 4), "E♭4")])
        let issues = try table.work.harpPedalIssues(partID: table.work.partIDs[0])

        #expect(issues.map(\.kind) == [.uncoveredNote])
        #expect(issues.map(\.fix) == [nil])
    }

    @Test
    func unknownPart_throws() throws {
        var work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            try work.pedalHarpPart(partID)
        }
    }

    @Test
    func wallTimeWork_fromATime_keepsTheEntriesBefore() throws {
        var notes = NoteTable<WallTime, Pitch>()

        notes.insert(attack: wallTime(0), duration: wallDuration(500), pitch: .c4)
        notes.insert(attack: wallTime(4_000), duration: wallDuration(500), pitch: "C♯4")

        var work = Work(content: .standardWall([Part(name: "Harp", noteTable: notes)], KeyTable()))

        try work.pedalHarpPart(work.partIDs[0])

        let before = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self)).harpPedals.first

        try work.pedalHarpPart(work.partIDs[0], from: .wall(wallTime(2_000)))

        let table = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self)).harpPedals

        #expect(table.first?.time == before?.time)
        #expect(table.first?.pedals == before?.pedals)
        #expect(table.map(\.time) == [wallTime(0), wallTime(4_000)])
        #expect(table.last?.pedals[letter: .c] == .sharp)
    }

    @Test
    func wallTimeWork_isPedaled() throws {
        var notes = NoteTable<WallTime, Pitch>()

        notes.insert(attack: wallTime(0), duration: wallDuration(500), pitch: .c4)
        notes.insert(attack: wallTime(4_000), duration: wallDuration(500), pitch: "C♯4")

        var work = Work(content: .standardWall([Part(name: "Harp", noteTable: notes)], KeyTable()))

        try work.pedalHarpPart(work.partIDs[0])

        let table = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self)).harpPedals

        #expect(table.map(\.time) == [wallTime(0), wallTime(4_000)])
        #expect(try work.harpPedalIssues(partID: work.partIDs[0]).isEmpty)
    }

    @Test
    func wallTimeWork_startsFromTheKey() throws {
        var notes = NoteTable<WallTime, Pitch>()

        notes.insert(attack: wallTime(0), duration: wallDuration(250), pitch: .g4)
        notes.insert(attack: wallTime(250), duration: wallDuration(250), pitch: "F♯4")
        notes.insert(attack: wallTime(500), duration: wallDuration(250), pitch: .d4)

        var work = try Work(content: .standardWall([Part(name: "Harp", noteTable: notes)],
                                                   makeWallKeyTable([(0, 1)])))

        try work.pedalHarpPart(work.partIDs[0])

        let table = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self)).harpPedals
        let key = try #require(Key.diatonic(fifths: 1, mode: .major))

        #expect(table.map(\.pedals) == [HarpPedals(key: key)])
    }

    @Test
    func wallTimeWork_withAScoreTime_throws() throws {
        var notes = NoteTable<WallTime, Pitch>()

        notes.insert(attack: wallTime(0), duration: wallDuration(500), pitch: .c4)

        var work = Work(content: .standardWall([Part(name: "Harp", noteTable: notes)], KeyTable()))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try work.pedalHarpPart(work.partIDs[0], from: .score(scoreTime(0)))
        }
    }

    @Test
    func wrongTimeBasis_throws() throws {
        var work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.pedalHarpPart(work.partIDs[0], from: .wall(wallTime(0)))
        }
    }
}
