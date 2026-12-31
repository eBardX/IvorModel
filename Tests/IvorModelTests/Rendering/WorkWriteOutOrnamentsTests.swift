// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkWriteOutOrnamentsTests {
}

// MARK: -

extension WorkWriteOutOrnamentsTests {
    private typealias Ornamentation = ScoreNotes.Ornamentation

    @Test
    func chosenNotesOnly() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, measuredTremolo()),
                                             WrittenNote(frac(1, 4), frac(1, 4), .d4, measuredTremolo())])
        let noteID = try #require(firstStrandNotes(of: work).first?.noteID)
        let standing = try work.writeOutOrnaments(of: [noteID])
        let notes = try firstStrandNotes(of: work)

        #expect(standing.count == 4)
        #expect(standing.contains(noteID))
        #expect(notes.map(\.duration.numberValue) == Array(repeating: frac(1, 16), count: 4) + [frac(1, 4)])
        #expect(notes.last?.ornamentation == measuredTremolo())
    }

    @Test
    func chosenRolledToneTakesTheRoll() throws {
        var work = try renderingWork(notes: [.c4, .e4, .g4].map { WrittenNote(0, frac(1, 4), $0, rollOrnamentation()) })
        let noteID = try #require(firstStrandNotes(of: work).last?.noteID)

        #expect(try work.writeOutOrnaments(of: [noteID]) == [noteID])
        #expect(try firstStrandNotes(of: work).map(\.attack.numberValue) == [0, frac(1, 32), frac(1, 16)])
        #expect(try firstStrandNotes(of: work).allSatisfy { $0.ornamentation == nil && $0.release.numberValue == frac(1, 4) })
    }

    @Test
    func extrasAreSharedOut() throws {
        let extras = Extras(elements: [.accent, .breathMark, loudVelocity()])
        let ornamentation = try Ornamentation(graceBefore: graceFigure([.d4], isSlashed: true),
                                              ornament: measuredTremolo().ornament)
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, extras: extras, ornamentation)])

        try work.writeOutOrnaments(of: Set(firstStrandNotes(of: work).map(\.noteID)))

        let notes = try firstStrandNotes(of: work)

        #expect(notes[0].extras == Extras(elements: [loudVelocity()]))
        #expect(notes[1].extras == Extras(elements: [.accent, loudVelocity()]))
        #expect(notes[2].extras == Extras(elements: [loudVelocity()]))
        #expect(notes.last?.extras == Extras(elements: [.breathMark, loudVelocity()]))
    }

    @Test
    func fermataAloneIsLeft() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, Ornamentation(fermata: Fermata()))])
        let original = work
        let noteIDs = try Set(firstStrandNotes(of: work).map(\.noteID))

        #expect(try work.writeOutOrnaments(of: noteIDs) == noteIDs)
        #expect(work == original)
    }

    @Test
    func fermataBecomesAMarkOverTheWrittenSpan() throws {
        let ornamentation = Ornamentation(ornament: measuredTremolo().ornament,
                                          fermata: Fermata(shape: .long))
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, ornamentation)])

        try work.writeOutOrnaments(of: Set(firstStrandNotes(of: work).map(\.noteID)))

        let marks = try firstScorePart(of: work).markTable

        #expect(marks.map(\.time) == [0])
        #expect(marks.map(\.mark) == [.fermata(Fermata(shape: .long), span: positiveDur(1, 4))])
        #expect(try firstStrandNotes(of: work).allSatisfy { $0.ornamentation == nil })
    }

    @Test
    func glideStaysOnTheLastPiece() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, endPitch: .g4, measuredTremolo())])

        try work.writeOutOrnaments(of: Set(firstStrandNotes(of: work).map(\.noteID)))

        #expect(try firstStrandNotes(of: work).map(\.endPitch) == [.c4, .c4, .c4, .g4])
    }

    //
    // In 4/4, a slashed figure before the beat takes a sixty-fourth, from before the beginning.
    //
    @Test(arguments: [(ScoreDuration.zero, scoreDuration(frac(1, 64)), scoreTime(frac(1, 64))),
                      (.quarter, scoreDuration(frac(17, 64)), scoreTime(frac(1, 64))),
                      (scoreDuration(frac(63, 64)), .zero, scoreTime(frac(1, 64)))])
    func leadIn_growsThePickup(pickup: ScoreDuration,
                               newPickup: ScoreDuration,
                               attack: ScoreTime) throws {
        var meterTable = MeterTable()

        try meterTable.insert(scoreTime: 0, meter: #require(Meter(plain: "4/4")))
        try meterTable.setPickup(pickup)

        var work = try renderingWork([renderingPart([WrittenNote(0, frac(1, 4), .c4, Ornamentation(graceBefore: graceBeforeTheBeat()))])],
                                     meterTable: meterTable)
        let noteID = try #require(firstStrandNotes(of: work).first?.noteID)

        try work.writeOutOrnaments(of: [noteID])

        #expect(work.meterTable?.pickup == newPickup)
        #expect(try firstStrandNotes(of: work).map(\.attack) == [0, attack])
        #expect(try firstStrandNotes(of: work).map(\.startPitch) == [.d5, .c4])
        #expect(try firstStrandNotes(of: work)[1].noteID == noteID)
    }

    @Test
    func leadIn_withNoMeterMovesTheMusic() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, Ornamentation(graceBefore: graceBeforeTheBeat()))])

        try work.writeOutOrnaments(of: Set(firstStrandNotes(of: work).map(\.noteID)))

        #expect(work.meterTable?.isEmpty == true)
        #expect(try firstStrandNotes(of: work).map(\.attack.numberValue) == [0, frac(1, 64)])
    }

    @Test
    func lockedWorkIsRefused() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4, measuredTremolo())])

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) { try work.writeOutOrnaments(of: []) }
    }

    @Test
    func neighborGetsShorter() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4),
                                             WrittenNote(frac(1, 4), frac(1, 4), .d4, Ornamentation(graceBefore: graceBeforeTheBeat()))])
        let noteIDs = try firstStrandNotes(of: work).map(\.noteID)

        try work.writeOutOrnaments(of: [noteIDs[1]])

        let notes = try firstStrandNotes(of: work)

        #expect(notes.map(\.duration.numberValue) == [frac(15, 64), frac(1, 64), frac(1, 4)])
        #expect(notes[0].noteID == noteIDs[0])
        #expect(notes[2].noteID == noteIDs[1])
    }

    //
    // A run of graced notes: only the chosen one's figure is written out.
    //
    @Test
    func runOfGracedNotesStops() throws {
        var work = try renderingWork(notes: (0..<5).map {
            try WrittenNote(frac($0, 4), frac(1, 4), .c4, Ornamentation(graceBefore: graceBeforeTheBeat()))
        })
        let noteID = try firstStrandNotes(of: work)[2].noteID

        try work.writeOutOrnaments(of: [noteID])

        #expect(try firstStrandNotes(of: work).map { $0.ornamentation?.graceBefore != nil } == [true, true, false, false, true, true])
    }

    @Test(arguments: 0..<48)
    func soundsTheSame(seed: Int) throws {
        var random = RandomOrnaments(seed: seed)
        var work = try random.work()
        let chosen = random.choice(from: work)
        let modes: [RenderingOptions.FermataMode] = [.notRealized, .stretchedNotes, .tempoChanges]
        let options = RenderingOptions(fermataMode: modes[seed % 3])
        let before = try OrnamentSound(work, options: options)
        let standing = try work.writeOutOrnaments(of: chosen)

        let difference = try OrnamentSound(work, options: options).difference(from: before)

        #expect(difference.isEmpty)

        //
        // Nothing is left to write out on what stands for the notes.
        //
        let written = work

        let isDone = try work.writeOutOrnaments(of: standing) == standing && work == written

        #expect(isDone)
    }

    @Test
    func unknownNoteIsRefused() throws {
        var work = try renderingWork(notes: [WrittenNote(0, frac(1, 4), .c4)])
        let noteID = NoteID()

        #expect(throws: Work.Error.unknownNoteID(noteID)) { try work.writeOutOrnaments(of: [noteID]) }
    }

    //
    // For a microsecond note, the time the figure takes rounds to nothing.
    //
    @Test(arguments: [(Number(1), [0, frac(1, 25)]), (frac(1, 1_000_000), [0])])
    func wallTime(seconds: Number,
                  attacks: [Number]) throws {
        typealias WallNotes = NoteTable<WallTime, NoteNumber>

        var table = WallNotes()

        let execution = WallNotes.GraceExecution(placement: .beforeBeat)
        let event = try #require(WallNotes.GraceFigure.Event(pitches: [62]))
        let figure = try #require(WallNotes.GraceFigure(events: [event], isSlashed: true, execution: execution))

        try table.insert(attack: 0,
                         duration: #require(WallDuration(numberValue: seconds)),
                         startPitch: 60,
                         endPitch: 60,
                         extras: nil,
                         ornamentation: WallNotes.Ornamentation(graceBefore: figure))

        let part = Part(name: "Wall", noteTable: table)
        var work = Work(content: .keyboardWall([part], KeyTable()))

        try work.writeOutOrnaments(of: Set(table.map(\.noteID)))

        let notes = try #require(work.part(part.partID, as: Part<WallTime, NoteNumber>.self)).strands[0].noteTable

        #expect(notes.map(\.attack.numberValue) == attacks)
        #expect(notes.last?.duration.numberValue == seconds)
    }
}
