// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

//
// The stored form of a work, as a project saves it (`SexpEncoder`), pinned byte for byte for
// each of the six kinds of content. A work's IDs are random, so the pinned text is the test's
// input: it must decode, and encoding the result must give exactly the same text back.
//
// The pins change only when the stored format is meant to change. To make new ones, run the
// tests with `IVOR_GOLDEN_OUTPUT` set to a directory: each test then writes a freshly built
// work's encoding there (as `<kind>.sexp`) instead of comparing, and the files' contents
// replace the strings below.
//
enum WorkGoldenFixture {

    // MARK: Internal Nested Types

    enum Kind: String {
        case absoluteScore
        case absoluteWall
        case keyboardScore
        case keyboardWall
        case standardScore
        case standardWall
    }

    // MARK: Internal Type Methods

    static func absoluteScoreWork() throws -> Work {
        let part = try _part(times: [0, 1, 2, 3].map(scoreTime),
                             durations: [1, 1, frac(1, 2)].map(scoreDuration),
                             pitches: [220, 330, 440].map { try #require(Frequency(uintValue: $0)) },
                             mark: .fermata(Fermata(shape: .short),
                                            span: positiveDur(1, 2)))

        return try _work(.absoluteScore([part], _tempoMap(), _meterTable(), _keyTable()),
                         partID: part.partID)
    }

    static func absoluteWallWork() throws -> Work {
        let part = try _part(times: [0, 1_000, 2_000, 3_000].map(wallTime),
                             durations: [1_000, 1_000, 500].map(wallDuration),
                             pitches: [220, 330, 440].map { try #require(Frequency(uintValue: $0)) },
                             mark: .caesura(nil))

        return try _work(.absoluteWall([part], _wallKeyTable()),
                         partID: part.partID)
    }

    static func golden(for kind: Kind) -> String {
        switch kind {
        case .absoluteScore:
            absoluteScoreGolden

        case .absoluteWall:
            absoluteWallGolden

        case .keyboardScore:
            keyboardScoreGolden

        case .keyboardWall:
            keyboardWallGolden

        case .standardScore:
            standardScoreGolden

        case .standardWall:
            standardWallGolden
        }
    }

    static func keyboardScoreWork() throws -> Work {
        let part = try _part(times: [0, 1, 2, 3].map(scoreTime),
                             durations: [1, 1, frac(1, 2)].map(scoreDuration),
                             pitches: [60, 64, 67].map { try #require(NoteNumber(uintValue: $0)) },
                             mark: .fermata(Fermata(shape: .long),
                                            span: positiveDur(1, 4)))

        return try _work(.keyboardScore([part], _tempoMap(), _meterTable(), _keyTable()),
                         partID: part.partID)
    }

    static func keyboardWallWork() throws -> Work {
        let part = try _part(times: [0, 1_000, 2_000, 3_000].map(wallTime),
                             durations: [1_000, 1_000, 500].map(wallDuration),
                             pitches: [60, 64, 67].map { try #require(NoteNumber(uintValue: $0)) },
                             mark: .caesura(nil))

        return try _work(.keyboardWall([part], _wallKeyTable()),
                         partID: part.partID)
    }

    static func standardScoreWork() throws -> Work {
        var part = try _part(times: [0, 1, 2, 3].map(scoreTime),
                             durations: [1, 1, frac(1, 2)].map(scoreDuration),
                             pitches: [Pitch.c4, .e4, .g4],
                             mark: .fermata(Fermata(shape: .short),
                                            span: positiveDur(1, 2)))

        // Standard pitch alone gets the full set of ornaments, which are spelled in it.
        try part.strands[0].noteTable.insert(attack: scoreTime(4),
                                             duration: scoreDuration(1),
                                             pitch: .c5,
                                             ornamentation: fullOrnamentation())

        return try _work(.standardScore([part], _tempoMap(), _meterTable(), _keyTable()),
                         partID: part.partID)
    }

    static func standardWallWork() throws -> Work {
        let part = try _part(times: [0, 1_000, 2_000, 3_000].map(wallTime),
                             durations: [1_000, 1_000, 500].map(wallDuration),
                             pitches: [Pitch.c4, .e4, .g4],
                             mark: .caesura(nil))

        return try _work(.standardWall([part], _wallKeyTable()),
                         partID: part.partID)
    }

    // MARK: Private Type Methods

    private static func _keyTable() throws -> KeyTable<ScoreTime> {
        try makeKeyTable([(0, 2), (2, -1)])
    }

    private static func _meterTable() throws -> MeterTable {
        try makeMeterTable([(0, "3/4"), (frac(3, 4), "2+2+3/8")])
    }

    private static func _part<TimeType: TimeProtocol, PitchType: PitchProtocol>(times: [TimeType],
                                                                                durations: [TimeType.DurationType],
                                                                                pitches: [PitchType],
                                                                                mark: Mark<TimeType>) throws -> Part<TimeType, PitchType> {
        typealias Notes = NoteTable<TimeType, PitchType>

        var noteTable = Notes()

        noteTable.insert(attack: times[0],
                         duration: durations[0],
                         pitch: pitches[0],
                         extras: sampleExtras("note"))

        noteTable.insert(attack: times[1],
                         duration: durations[1],
                         startPitch: pitches[1],
                         endPitch: pitches[2])

        try noteTable.insert(attack: times[2],
                             duration: durations[2],
                             pitch: pitches[2],
                             ornamentation: Notes.Ornamentation(arpeggio: Notes.Arpeggio(group: 1,
                                                                                         direction: .up)))

        var dynamicMap = DynamicMap<TimeType>()

        dynamicMap.insert(time: times[0], dynamic: .p)
        dynamicMap.insert(time: times[2], dynamic: .f, extras: sampleExtras("dynamic"))

        var instrumentTable = InstrumentTable<TimeType>()

        instrumentTable.insert(time: times[0], instrumentID: Fixtures.flute)
        instrumentTable.insert(time: times[2], instrumentID: Fixtures.oboe, extras: sampleExtras("instrument"))
        instrumentTable.insert(time: times[3], instrumentID: nil)

        var panMap = PanMap<TimeType>()

        panMap.insert(time: times[1], pan: Fixtures.leftPan)

        var sustain = PedalTable<TimeType>()

        sustain.insert(time: times[0], level: .down)
        sustain.insert(time: times[3], level: .up)

        var markTable = MarkTable<TimeType>()

        markTable.insert(time: times[2], mark: mark)

        return Part(name: "Golden",
                    noteTable: noteTable,
                    dynamicMap: dynamicMap,
                    instrumentTable: instrumentTable,
                    panMap: panMap,
                    pedals: [.sustain: sustain],
                    markTable: markTable,
                    interpretationRules: InterpretationRules(caesura: positiveSeconds(1, 2)),
                    targetGrade: .amateur,
                    extras: sampleExtras("part"))
    }

    private static func _tempoMap() -> TempoMap {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: scoreTime(0), tempo: Tempo(120))
        tempoMap.insert(scoreTime: scoreTime(2), tempo: Fixtures.slowTempo, extras: sampleExtras("tempo"))

        return tempoMap
    }

    private static func _wallKeyTable() throws -> KeyTable<WallTime> {
        try makeWallKeyTable([(0, 2), (2_000, -1)])
    }

    private static func _work(_ content: Work.Content,
                              partID: PartID) throws -> Work {
        let flute = try #require(Patch(.generalMIDI1(program: 74)))
        let oboe = try #require(Patch(.generalMIDI1(program: 69)))
        let realization = try Realization(name: Work.defaultRealizationName,
                                          defaults: PatchTable([Fixtures.flute: #require(PatchTable.Assignment(patch: flute))]),
                                          partTables: [partID: PatchTable([Fixtures.oboe: #require(PatchTable.Assignment(patch: oboe,
                                                                                                                         channel: 3))])])

        let fluteProgram = try #require(Instrument.DefaultProgram(program: 74))
        let fluteSound = try #require(Instrument.SoundID(stringValue: "wind.flutes.flute"))
        let fluteDefinition = try #require(Instrument(name: "Flute",
                                                      shortName: "Fl.",
                                                      profile: Instrument.Profile(family: .woodwind,
                                                                                  soundID: fluteSound,
                                                                                  defaultProgram: fluteProgram)))
        let oboeDefinition = try #require(Instrument(name: "Oboe d'Amore",
                                                     profile: Instrument.Profile(transposition: Instrument.Transposition(stringValue: "-m3"))))

        return Work(name: "Golden",
                    content: content,
                    extras: sampleExtras("work"),
                    interpretationRules: fullInterpretationRules(),
                    instruments: [Fixtures.flute: fluteDefinition,
                                  Fixtures.oboe: oboeDefinition,
                                  Fixtures.vanilla: .vanilla],
                    defaultInstrumentID: Fixtures.vanilla,
                    realizations: [realization])
    }
}
