// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkWrittenPitchMapTests {
}

// MARK: -

extension WorkWrittenPitchMapTests {
    @Test
    func aClefThatReadsAtPitchStandsInForTheTransposition() throws {
        var part = Part<ScoreTime, Pitch>(name: "Guitar")

        part.instrumentTable.insert(time: 0, instrumentID: instrumentID("Guitar8vb"))
        part.instrumentTable.insert(time: 4, instrumentID: instrumentID("ClarinetBb"))

        for (clef, expected) in [("treble8vb", Pitch.c4), ("treble", "C5"), ("bass", "C5"), ("nonsense", "C5")] {
            part.strands[0].extras = Extras(elements: [Extra(name: Extra.exportClef.name, values: [.string(clef)])])

            let work = try makeTransposingWork(part, keys: [])

            for map in [work.writtenPitchMap(for: part), work.writtenPitchMap(for: part, strand: part.strands[0])] {
                #expect(map.writtenPitch(forConcert: .c4, at: 0) == expected)
                #expect(map.concertPitch(forWritten: expected, at: 0) == .c4)
                #expect(map.writtenPitch(forConcert: .c4, at: 4) == "D4")
            }
        }
    }

    @Test
    func aStrandTakesItsStaffsClefAndAPartNeedsThemAllToAgree() throws {
        var instruments = InstrumentTable<ScoreTime>()

        instruments.insert(time: 0, instrumentID: instrumentID("Guitar8vb"))

        let part = Part<ScoreTime, Pitch>(name: "Guitars",
                                          strands: [staffStrand(1, "treble"),
                                                    staffStrand(2, "treble8vb"),
                                                    staffStrand(2, nil),
                                                    staffStrand(3, nil)],
                                          instrumentTable: instruments)
        let work = try makeTransposingWork(part, keys: [])

        #expect(part.strands.map { work.writtenPitchMap(for: part, strand: $0).isIdentity } == [false, true, true, false])
        #expect(!work.writtenPitchMap(for: part).isIdentity)
    }

    @Test
    func concertPitch_undoesWrittenPitch() throws {
        let (work, part) = try makeTransposingWork()
        let map = work.writtenPitchMap(for: part)

        #expect(map.concertPitch(forWritten: "D4", at: 0) == .c4)
        #expect(map.concertPitch(forWritten: "Eb4", at: 4) == .c4)
        #expect(map.concertPitch(forWritten: .c4, at: 8) == .c4)
    }

    @Test
    func consecutiveEqualTranspositionsCollapse() throws {
        var part = Part<ScoreTime, Pitch>(name: "Winds")

        part.instrumentTable.insert(time: 0, instrumentID: instrumentID("ClarinetBb"))
        part.instrumentTable.insert(time: 2, instrumentID: instrumentID("TrumpetBb"))

        let work = try makeTransposingWork(part, keys: [])
        let map = work.writtenPitchMap(for: part)

        #expect(map.transpositionChanges.map(\.time) == [0])
        #expect(try map.transpositionChanges.map(\.transposition) == [makeTransposition("-M2")])
    }

    @Test
    func gapsResolveToTransposingDefault() throws {
        let (work, part) = try makeTransposingWork()
        let map = work.writtenPitchMap(for: part)

        #expect(try map.transposition(at: 0) == makeTransposition("-M2"))
        #expect(try map.transposition(at: 3) == makeTransposition("-M2"))
        #expect(map.writtenPitch(forConcert: .c4, at: 0) == "D4")
    }

    @Test
    func identity() throws {
        var part = Part<ScoreTime, Pitch>(name: "Flute")

        part.instrumentTable.insert(time: 2, instrumentID: Fixtures.flute)

        let work = try Work(content: .standardScore([part], TempoMap(), MeterTable(), makeKeyTable([(0, 2), (4, -1)])),
                            instruments: Fixtures.instruments,
                            defaultInstrumentID: Fixtures.vanilla)
        let map = work.writtenPitchMap(for: part)

        #expect(map.isIdentity)
        #expect(map.writtenPitch(forConcert: "F#4", at: 1) == "F#4")
        #expect(map.concertPitch(forWritten: "Bb4", at: 5) == "Bb4")
        #expect(map.writtenKey(at: 5) == key(-1))
        #expect(map.writtenKeyChanges.map(\.time) == [0, 4])
        #expect(map.writtenKeyChanges.map(\.key) == [key(2), key(-1)])
    }

    @Test
    func keyChangesMergeWithTranspositionChanges() throws {
        let (work, part) = try makeTransposingWork()
        let map = work.writtenPitchMap(for: part)

        #expect(!map.isIdentity)
        #expect(map.writtenKeyChanges.map(\.time) == [0, 4, 6, 8])
        #expect(map.writtenKeyChanges.map(\.key) == [key(2), key(-3), key(-1), key(2)])
    }

    @Test
    func midPartChange() throws {
        let (work, part) = try makeTransposingWork()
        let map = work.writtenPitchMap(for: part)

        #expect(map.transpositionChanges.map(\.time) == [0, 4, 8])
        #expect(try map.transpositionChanges.map(\.transposition) == [makeTransposition("-M2"),
                                                                      makeTransposition("-m3"),
                                                                      nil])
        #expect(try map.transposition(at: 5) == makeTransposition("-m3"))
        #expect(map.transposition(at: 9) == nil)
        #expect(map.writtenPitch(forConcert: .c4, at: 4) == "Eb4")
        #expect(map.writtenPitch(forConcert: .c4, at: 8) == .c4)
        #expect(map.writtenKey(at: 7) == key(-1))
    }

    @Test
    func noKey() throws {
        var part = Part<ScoreTime, Pitch>(name: "Clarinet")

        part.instrumentTable.insert(time: 0, instrumentID: instrumentID("ClarinetBb"))

        let work = try makeTransposingWork(part, keys: [])
        let map = work.writtenPitchMap(for: part)

        #expect(map.writtenKey(at: 0) == nil)
        #expect(map.writtenKeyChanges.isEmpty)
        #expect(map.writtenPitch(forConcert: .c4, at: 0) == "D4")
    }

    @Test
    func strandTable() throws {
        var part = Part<ScoreTime, Pitch>(name: "Winds")
        var strandTable = InstrumentTable<ScoreTime>()

        part.instrumentTable.insert(time: 0, instrumentID: Fixtures.flute)
        strandTable.insert(time: 0, instrumentID: instrumentID("ClarinetA"))
        part.strands[0].instrumentTable = strandTable

        let work = try makeTransposingWork(part, keys: [(0, 0)])

        #expect(work.writtenPitchMap(for: part).isIdentity)
        #expect(work.writtenPitchMap(for: part, strand: part.strands[0]).writtenKey(at: 0) == key(-3))
    }

    @Test
    func wallTime() throws {
        var part = Part<WallTime, Pitch>(name: "Guitar")

        part.instrumentTable.insert(time: .zero, instrumentID: instrumentID("Guitar8vb"))

        var keys = KeyTable<WallTime>()

        try keys.insert(time: .zero, key: key(1))

        let work = try Work(content: .standardWall([part], keys),
                            instruments: makeTransposingInstruments(),
                            defaultInstrumentID: Fixtures.vanilla)
        let map = work.writtenPitchMap(for: part)

        #expect(map.writtenPitch(forConcert: .c4, at: .zero) == "C5")
        #expect(map.writtenKey(at: .zero) == key(1))
    }
}
