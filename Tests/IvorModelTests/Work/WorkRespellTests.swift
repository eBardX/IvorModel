// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkRespellTests {
}

// MARK: -

extension WorkRespellTests {
    @Test
    func respell_all_matchesConvertingTheKeys() throws {
        let written: [Pitch] = [.c4, .dSharp4, .g4, .aSharp4, .gSharp4, .fSharp4, .dSharp4, .cSharp4]
        var work = RespellFixture.makeWork([RespellFixture.melody(written)])

        try work.respell()

        #expect(try RespellFixture.pitches(work, 0) == RespellFixture.spelled(written))
    }

    @Test
    func respell_all_spellsFromContext() throws {
        var work = RespellFixture.makeWork([RespellFixture.melody([.dSharp4, .f4, .g4, .gSharp4, .aSharp4, .c5, .d5, .dSharp5])])

        try work.respell()

        #expect(try RespellFixture.pitches(work, 0) == [.eFlat4, .f4, .g4, .aFlat4, .bFlat4, .c5, .d5, .eFlat5])
    }

    @Test
    func respell_allAlongsideAll_spellsEachPartWithTheOthers() throws {
        let sharps: [Pitch] = [.dSharp4, .g4, .aSharp4, .dSharp5]
        let horn: [Pitch] = [.gSharp4]
        var work = RespellFixture.makeWork([RespellFixture.melody(sharps), RespellFixture.melody(horn, name: "Horn")])

        try work.respell(scope: .all,
                         alongside: .all)

        let merged = try RespellFixture.spelled(interleaving: sharps, with: horn)

        #expect(try RespellFixture.pitches(work, 0) == merged.first)
        #expect(try RespellFixture.pitches(work, 1) == merged.second)
    }

    @Test
    func respell_companions_steerTheSpelling() throws {
        var alone = RespellFixture.makeWork([RespellFixture.melody([.gSharp4], name: "Horn"), RespellFixture.eFlatContext()])
        var alongside = alone

        try alone.respell(scope: Work.Scope(parts: [alone.partIDs[0]]))
        try alongside.respell(scope: Work.Scope(parts: [alongside.partIDs[0]]),
                              alongside: Work.Scope(parts: [alongside.partIDs[1]]))

        #expect(RespellFixture.spelled([.gSharp4]) == [.gSharp4])
        #expect(try RespellFixture.pitches(alone, 0) == [.gSharp4])
        #expect(try RespellFixture.pitches(alongside, 0) == [.aFlat4])
        #expect(try RespellFixture.pitches(alongside, 1) == RespellFixture.eFlatContextPitches)
    }

    @Test
    func respell_companionSelection_steersOnlyWithItsNotes() throws {
        let sharps: [Pitch] = [.cSharp4, .fSharp4, .gSharp4]
        let flats = Strand(noteTable: RespellFixture.noteTable(RespellFixture.eFlatContextPitches, from: 1))
        let strings = Part(name: "Strings",
                           strands: [flats, Strand(noteTable: RespellFixture.noteTable(sharps, from: 1))])
        let work = RespellFixture.makeWork([RespellFixture.melody([.gSharp4], name: "Horn"), strings])
        let horn = Work.Scope(parts: [work.partIDs[0]])
        var byStrand = work
        var byNotes = work
        var byOneNote = work

        try byStrand.respell(scope: horn, alongside: Work.Scope(strands: [flats.strandID]))
        try byNotes.respell(scope: horn, alongside: Work.Scope(notes: flats.noteTable.map(\.noteID)))
        try byOneNote.respell(scope: horn, alongside: Work.Scope(notes: [#require(strings.strands[1].noteTable.first?.noteID)]))

        #expect(try RespellFixture.pitches(byStrand, 0) == [.aFlat4])
        #expect(try RespellFixture.pitches(byNotes, 0) == [.aFlat4])
        #expect(try RespellFixture.pitches(byOneNote, 0) == [.gSharp4])
    }

    @Test
    func respell_gracesAndPartnersAreRespelled() throws {
        var notes = ScoreNotes()
        let ornamentation = try ScoreNotes.Ornamentation(graceBefore: graceFigure([.dSharp5]),
                                                         graceAfter: nil,
                                                         ornament: ornament(.trill, .step(.above, written: .bSharp4)),
                                                         arpeggio: nil,
                                                         fermata: nil)

        try notes.insert(attack: 0, duration: 1, pitch: .aSharp4, ornamentation: ornamentation)

        var work = RespellFixture.makeWork([Part(name: "Flute", noteTable: notes), RespellFixture.eFlatContext()])

        try work.respell(scope: Work.Scope(parts: [work.partIDs[0]]),
                         alongside: Work.Scope(parts: [work.partIDs[1]]))

        let note = try #require(RespellFixture.part(work, 0).strands[0].noteTable.first)

        #expect(note.startPitch == .bFlat4)
        #expect(note.ornamentation?.graceBefore?.pitches == [.eFlat5])
        #expect(note.ornamentation?.ornament?.partner == .step(.above, written: .c5))
    }

    @Test
    func respell_keepsKeysIDsTimesAndExtras() throws {
        let written: [Pitch] = [.dSharp4, .f4, .g4, .gSharp4, .aSharp4]
        var noteTable = NoteTable<ScoreTime, Pitch>()

        for (index, pitch) in written.enumerated() {
            noteTable.insert(attack: scoreTime(Number(index)),
                             duration: scoreDuration(1),
                             pitch: pitch,
                             extras: Extras(elements: [.accent]))
        }

        var work = RespellFixture.makeWork([Part(name: "Oboe", noteTable: noteTable)])
        let before = try Array(RespellFixture.part(work, 0).strands[0].noteTable)

        try work.respell()

        let after = try Array(RespellFixture.part(work, 0).strands[0].noteTable)
        let toKeys = StandardToKeyboardPitchConverter()

        #expect(after.map(\.noteID) == before.map(\.noteID))
        #expect(after.map(\.attack) == before.map(\.attack))
        #expect(after.map(\.duration) == before.map(\.duration))
        #expect(after.map(\.extras) == before.map(\.extras))
        #expect(after.map { toKeys.convert($0.startPitch) } == before.map { toKeys.convert($0.startPitch) })
        #expect(after.map(\.startPitch) != before.map(\.startPitch))
    }

    @Test
    func respell_keyboardWork_throwsPitchNotationMismatch() throws {
        var part = Part<ScoreTime, NoteNumber>(name: "Piano")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: 60)

        var work = Work(content: .keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.respell()
        }
    }

    @Test
    func respell_lockedWork_throwsAndLeavesWorkUnchanged() {
        var (work, partID) = makeLockedWorkSB()

        #expect(throws: Work.Error.workIsLocked) {
            try work.respell(scope: Work.Scope(parts: [partID]))
        }

        #expect(work.pitchRange?.lowerBound as? Pitch == .c4)
    }

    @Test
    func respell_noteScope_respellsOnlyThoseNotes() throws {
        var work = RespellFixture.makeWork([RespellFixture.melody([.dSharp4, .f4, .g4, .gSharp4, .aSharp4])])
        let noteIDs = try RespellFixture.part(work, 0).strands[0].noteTable.map(\.noteID)

        try work.respell(scope: Work.Scope(notes: [noteIDs[3]]))

        #expect(try RespellFixture.pitches(work, 0) == [.dSharp4, .f4, .g4, .aFlat4, .aSharp4])
    }

    @Test
    func respell_partIsNeverItsOwnCompanion() throws {
        //
        // Both parts are respelled, alongside the strings only: the horn hears the strings, and
        // the strings, with no other companion, are spelled alone.
        //
        var work = RespellFixture.makeWork([RespellFixture.melody([.gSharp4], name: "Horn"), RespellFixture.eFlatContext()])

        try work.respell(scope: .all,
                         alongside: Work.Scope(parts: [work.partIDs[1]]))

        #expect(try RespellFixture.pitches(work, 0) == [.aFlat4])
        #expect(try RespellFixture.pitches(work, 1) == RespellFixture.spelled(RespellFixture.eFlatContextPitches))
    }

    @Test
    func respell_pitchWithNoKey_keepsItsSpelling() throws {
        let written: [Pitch] = [.dSharp4, .gSharp9, .g4, .aSharp4]
        var work = RespellFixture.makeWork([RespellFixture.melody(written)])

        try work.respell()

        let result = try RespellFixture.pitches(work, 0)

        #expect(result[1] == .gSharp9)
        #expect([result[0], result[2], result[3]] == RespellFixture.spelled([.dSharp4, .g4, .aSharp4]))
    }

    @Test
    func respell_strandScope_unchosenStrandFillsTheContext() throws {
        let rightHand = Strand(name: "RH", noteTable: RespellFixture.noteTable([.gSharp4]))
        let leftHand = Strand(name: "LH", noteTable: RespellFixture.noteTable(RespellFixture.eFlatContextPitches, from: 1))
        var work = RespellFixture.makeWork([Part(name: "Piano",
                                                 strands: [rightHand, leftHand])])
        let strandIDs = try RespellFixture.part(work, 0).strandIDs

        try work.respell(scope: Work.Scope(strands: [strandIDs[0]]))

        #expect(RespellFixture.spelled([.gSharp4]) == [.gSharp4])
        #expect(try RespellFixture.pitches(work, 0, strand: 0) == [.aFlat4])
        #expect(try RespellFixture.pitches(work, 0, strand: 1) == RespellFixture.eFlatContextPitches)
    }

    @Test
    func respell_timesSteerTheSpelling() throws {
        //
        // The A♭ steps up to A, so it's G♯, unless the step is in another part.
        //
        let notes: [Pitch] = [.c4, .e4, .g4, .c5, .aFlat4, .a4, .f4, .c4]
        var work = RespellFixture.makeWork([RespellFixture.melody(notes)])
        var split = RespellFixture.makeWork([RespellFixture.melody(Array(notes[..<5])),
                                             Part(name: "Oboe",
                                                  noteTable: RespellFixture.noteTable(Array(notes[5...]), from: 5))])

        try work.respell()
        try split.respell(alongside: .all)

        #expect(try RespellFixture.pitches(work, 0)[4] == .gSharp4)
        #expect(try RespellFixture.pitches(split, 0)[4] == .aFlat4)
    }

    @Test
    func respell_unknownCompanion_throws() {
        var work = RespellFixture.makeWork([RespellFixture.melody([.c4])])
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            try work.respell(alongside: Work.Scope(parts: [partID]))
        }
    }

    @Test
    func respell_unknownScope_throws() {
        var work = RespellFixture.makeWork([RespellFixture.melody([.c4])])
        let noteID = NoteID()

        #expect(throws: Work.Error.unknownNoteID(noteID)) {
            try work.respell(scope: Work.Scope(notes: [noteID]))
        }
    }

    @Test
    func respell_wallTime_respells() throws {
        var noteTable = NoteTable<WallTime, Pitch>()
        let written: [Pitch] = [.dSharp4, .f4, .g4, .gSharp4, .aSharp4, .c5, .d5, .dSharp5]

        for (index, pitch) in written.enumerated() {
            noteTable.insert(attack: wallTime(UInt(index) * 500), duration: wallDuration(500), pitch: pitch)
        }

        var work = Work(content: .standardWall([Part(name: "Flute", noteTable: noteTable)], KeyTable()))

        try work.respell()

        let part = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self))

        #expect(part.strands[0].noteTable.map(\.startPitch) == RespellFixture.spelled(written))
    }
}
