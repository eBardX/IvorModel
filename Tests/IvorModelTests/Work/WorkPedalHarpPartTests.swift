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
    func addingMuffles_dampsTheStringsStillRingingAtTheChange() throws {
        //
        // F2 (wire) and F4 (gut) both still ring when F moves for the F♯5 at 1/2 (2 s later).
        //
        var work = try harpWork([WrittenNote(0, frac(1, 4), .f2),
                                 WrittenNote(0, frac(1, 4), .f4),
                                 WrittenNote(frac(1, 2), frac(1, 4), "F♯5")])
        let partID = work.partIDs[0]

        try work.pedalHarpPart(partID, addingMuffles: true)

        let part = try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self))

        #expect(part.harpMuffles.map(\.time) == [scoreTime(frac(1, 2))])
        #expect(part.harpMuffles.map(\.muffle) == [.strings([HarpString(.f2), HarpString(.f4)])])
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
                                 WrittenNote(frac(3, 2), frac(1, 4), .f4),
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
    func threePedalsAtOnce_stillCoversEveryNote() throws {
        //
        // C, D and E all change at 1/4, with no time before: an impossible combination, reported,
        // but every note is covered.
        //
        let table = try pedaledHarpPart([WrittenNote(0, frac(1, 4), .c4),
                                         WrittenNote(0, frac(1, 4), .d4),
                                         WrittenNote(0, frac(1, 4), .e4),
                                         WrittenNote(frac(1, 4), frac(1, 4), "C♯4"),
                                         WrittenNote(frac(1, 4), frac(1, 4), "D♯4"),
                                         WrittenNote(frac(1, 4), frac(1, 4), "E♭4")])
        let kinds = try harpIssueKinds(table.work)

        #expect(!kinds.contains(.uncoveredNote))
        #expect(kinds.contains(.tooManyPedals))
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
