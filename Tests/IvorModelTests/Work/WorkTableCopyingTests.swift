// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkTableCopyingTests {
    private let inPlace = DirectedDuration(duration: ScoreDuration.zero, direction: .same)
}

// MARK: -

extension WorkTableCopyingTests {
    @Test
    func copyableTables_areThoseThatWouldChangeTheWork() throws {
        let source = try makeTableCopyingSource()
        let noteIDs = Set(source.content.body.noteIDs)
        let empty = makeStandardScoreWork([])
        var locked = empty

        locked.isLocked = true

        #expect(empty.copyableTables(spanning: noteIDs, from: source, movedBy: earlier(2)) == [.key, .meter, .tempo])
        #expect(source.copyableTables(spanning: noteIDs, from: source, movedBy: inPlace).isEmpty)
        #expect(empty.copyableTables(spanning: [], from: source, movedBy: inPlace).isEmpty)
        #expect(empty.copyableTables(spanning: noteIDs, from: source, movedBy: earlier(3)).isEmpty)
        #expect(empty.copyableTables(spanning: noteIDs, from: empty, movedBy: inPlace).isEmpty)
        #expect(locked.copyableTables(spanning: noteIDs, from: source, movedBy: inPlace).isEmpty)
    }

    @Test
    func copyableTables_defaultTempoIntoAnotherTempo() {
        let source = makeStandardScoreWork([(0, 1, .c4)])
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(120))

        let work = Work(content: .standardScore([], tempoMap, MeterTable(), KeyTable()))

        #expect(work.copyableTables(spanning: Set(source.content.body.noteIDs),
                                    from: source,
                                    movedBy: later(1)) == [.tempo])
    }

    @Test
    func copyTables_changesOnlyThoseNamed() throws {
        let source = try makeTableCopyingSource()
        let noteIDs = Set(source.content.body.noteIDs)
        let original = makeStandardScoreWork([(0, 1, .c4)])

        for table in Work.CopiedTable.allCases {
            var work = original

            try work.copyTables([table], spanning: noteIDs, from: source, movedBy: later(1))

            #expect((work.scoreKeyTable == original.scoreKeyTable) == (table != .key))
            #expect((work.meterTable == original.meterTable) == (table != .meter))
            #expect((work.tempoMap == original.tempoMap) == (table != .tempo))
            #expect(work.content.body.noteIDs == original.content.body.noteIDs)
        }
    }

    @Test
    func copyTables_dropsTheExtrasOfCutRamps() throws {
        //
        // Both ramps run 4 whole notes by their extras: the source's is cut at its end, and the
        // work's where the span starts.
        //
        let ramp = Extras(elements: [Extra(name: Extra.rampStartTempo.name, values: [.double(60)]),
                                     Extra(name: Extra.rampEndTempo.name, values: [.double(120)]),
                                     Extra(name: Extra.rampDuration.name, values: [.double(4)])])
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 0, tempo: Tempo(60), extras: ramp)
        tempoMap.insert(scoreTime: 4, tempo: Tempo(120), extras: sampleExtras("end"))

        let source = makeTempoWork(tempoMap, notes: [(0, 2)])
        let whole = makeTempoWork(tempoMap, notes: [(0, 4)])
        var cut = source
        var kept = makeTempoWork(TempoMap(), notes: [])

        try cut.copyTables([.tempo], spanning: allNoteIDs(source), from: source, movedBy: later(1))
        try kept.copyTables([.tempo], spanning: allNoteIDs(whole), from: whole, movedBy: later(1))

        let cutExtras = try #require(cut.tempoMap).compactMap(\.extras)
        let keptExtras = try #require(kept.tempoMap).compactMap(\.extras)

        #expect(cutExtras == [sampleExtras("end")])
        #expect(keptExtras == [ramp])
    }

    @Test
    func copyTables_errorsChangeNothing() throws {
        let source = try makeTableCopyingSource()
        let noteIDs = allNoteIDs(source)
        let wall = makeC4WallWork([(0, 1_000)])
        let original = makeStandardScoreWork([(0, 1, .c4)])
        let unknownID = NoteID()
        var work = original
        var wallWork = wall
        var (locked, _) = makeLockedWorkSB()

        #expect(throws: Work.Error.workIsLocked) {
            try locked.copyTables([.key], spanning: noteIDs, from: source, movedBy: inPlace)
        }
        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.copyTables([.key], spanning: allNoteIDs(wall), from: wall, movedBy: inPlace)
        }
        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try work.copyTables([.key], spanning: noteIDs, from: source, movedBy: laterWall(0))
        }
        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try wallWork.copyTables([.tempo], spanning: allNoteIDs(wall), from: wall, movedBy: laterWall(0))
        }
        #expect(throws: Work.Error.unknownNoteID(unknownID)) {
            try work.copyTables([.key], spanning: [unknownID], from: source, movedBy: inPlace)
        }
        #expect {
            try work.copyTables([.key], spanning: noteIDs, from: source, movedBy: earlier(3))
        } throws: { error in
            guard case let .transformFailure(kind, partID, _) = error as? Work.Error
            else { return false }

            return kind == .move && partID == source.partIDs[0]
        }
        #expect(work.scoreKeyTable == original.scoreKeyTable)
        #expect(work.meterTable == original.meterTable)
        #expect(work.tempoMap == original.tempoMap)
        #expect(wallWork.wallKeyTable == wall.wallKeyTable)
    }

    @Test
    func copyTables_pitchNotationsMayDiffer() throws {
        let source = try makeTableCopyingSource()
        var work = makeKeyboardScoreWork([60])

        try work.copyTables([.key, .meter, .tempo], spanning: allNoteIDs(source), from: source, movedBy: later(1))

        #expect(try summary(of: #require(work.meterTable)) == ["4/4@3", "3/4@5"])
    }

    @Test
    func copyTables_wallTimeKeys() throws {
        let source = try makeWallKeyWork(makeWallKeyTable([(0, 1), (1_500, 2)]))
        var work = try makeWallKeyWork(makeWallKeyTable([(0, -1)]), pitches: [.c4, .d4, .e4, .f4])

        #expect(work.copyableTables(spanning: allNoteIDs(source), from: source, movedBy: laterWall(1_000)) == [.key])

        try work.copyTables([.key], spanning: allNoteIDs(source), from: source, movedBy: laterWall(1_000))

        let body = try #require(work.content.body as? Work.WallBody<Pitch>)

        #expect(body.keyTable.map(\.time) == [wallTime(0), wallTime(1_000), wallTime(2_500), wallTime(3_000)])
        #expect(body.keyTable.map(\.key) == [key(-1), key(1), key(2), key(-1)])
    }

    //
    // A passage copied to a new part of an empty work, with every table, counts, lasts and is
    // keyed as it did.
    //
    @Test
    func copyTables_withItsNotes_keepsAPassage() throws {
        let source = try makeTableCopyingSource()
        let noteIDs = allNoteIDs(source)
        var work = makeStandardScoreWork([])

        try work.copyNotesToNewParts(noteIDs, from: source, movedBy: earlier(2))
        try work.copyTables([.key, .meter, .tempo], spanning: noteIDs, from: source, movedBy: earlier(2))

        let sourceMeters = try #require(source.meterTable)
        let sourceSeconds = wallSeconds(source)
        let meters = try #require(work.meterTable)
        let seconds = wallSeconds(work)

        for tick in 0..<64 {
            let time = scoreTime(frac(tick, 16))
            let sourceTime = time + scoreDuration(2)
            let sourcePosition = try #require(sourceMeters.position(at: sourceTime))
            let position = try #require(meters.position(at: time))

            #expect(position.bar == sourcePosition.bar - 2)
            #expect(position.beat == sourcePosition.beat)
            #expect(position.offset == sourcePosition.offset)
            #expect(work.tempoMap?[time] == source.tempoMap?[sourceTime])
            #expect(work.scoreKeyTable?.key(at: time) == source.scoreKeyTable?.key(at: sourceTime))
        }

        #expect(isClose(seconds(4), sourceSeconds(6) - sourceSeconds(2)))
    }
}
