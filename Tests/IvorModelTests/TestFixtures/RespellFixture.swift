// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

//
// Works and lookups for respelling, and `spelled`, the oracle a respelling is checked against.
//
enum RespellFixture {

    // MARK: Internal Type Properties

    //
    // An E♭-major line, one note per beat from beat 1, so it interleaves with a one-note part
    // at beat 0.
    //
    static let eFlatContextPitches: [Pitch] = [.eFlat4, .bFlat4, .c5, .f4, .g4, .eFlat5]

    // MARK: Internal Type Methods

    static func eFlatContext() -> Part<ScoreTime, Pitch> {
        Part(name: "Strings",
             noteTable: noteTable(eFlatContextPitches, from: 1))
    }

    static func makeWork(_ parts: [Part<ScoreTime, Pitch>]) -> Work {
        Work(content: .standardScore(parts, TempoMap(), MeterTable(), KeyTable()))
    }

    static func melody(_ pitches: [Pitch],
                       name: String = "Melody") -> Part<ScoreTime, Pitch> {
        Part(name: name,
             noteTable: noteTable(pitches))
    }

    //
    // One note per beat, every `step` beats from `start`.
    //
    static func noteTable(_ pitches: [Pitch],
                          from start: Int = 0,
                          step: Int = 1) -> NoteTable<ScoreTime, Pitch> {
        var noteTable = NoteTable<ScoreTime, Pitch>()

        for (index, pitch) in pitches.enumerated() {
            noteTable.insert(attack: scoreTime(Number(start + index * step)),
                             duration: scoreDuration(1),
                             pitch: pitch)
        }

        return noteTable
    }

    static func part(_ work: Work,
                     _ index: Int) throws -> Part<ScoreTime, Pitch> {
        try #require(work.part(work.partIDs[index], as: Part<ScoreTime, Pitch>.self))
    }

    static func pitches(_ work: Work,
                        _ index: Int,
                        strand: Int = 0) throws -> [Pitch] {
        try part(work, index).strands[strand].noteTable.map(\.startPitch)
    }

    //
    // `pitches` spelled as one sequence through the converters, the oracle for Respell.
    //
    static func spelled(_ pitches: [Pitch]) -> [Pitch] {
        let keys = StandardToKeyboardPitchConverter().convert(pitches).compactMap(\.self)

        return KeyboardToStandardPitchConverter().convert(keys).compactMap(\.self)
    }

    //
    // `first` (one note per beat from 0) and `second` (one note per beat from 0, sounding with
    // `first`'s notes, above or below them) spelled as one sequence in performance order, split
    // back into the two.
    //
    static func spelled(interleaving first: [Pitch],
                        with second: [Pitch]) throws -> (first: [Pitch], second: [Pitch]) {
        var sequence: [(Int, Pitch)] = []

        for index in 0..<max(first.count, second.count) {
            let pair = [index < first.count ? (0, first[index]) : nil,
                        index < second.count ? (1, second[index]) : nil].compactMap(\.self)

            sequence += pair.sorted { $0.1 < $1.1 }
        }

        let result = spelled(sequence.map(\.1))

        try #require(result.count == sequence.count)

        let tagged = zip(sequence.map(\.0), result)

        return (tagged.filter { $0.0 == 0 }.map(\.1), tagged.filter { $0.0 == 1 }.map(\.1))
    }
}
