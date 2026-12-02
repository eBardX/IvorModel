// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

//
// Converting to standard pitch spells each part alongside every other part, as Respell does
// with every part as companions.
//
struct WorkConvertCompanionsTests {
}

// MARK: -

extension WorkConvertCompanionsTests {
    @Test
    func absoluteToStandard_unconvertibleCompanion_failsOnlyItsOwnPart() throws {
        let flute = Self._absoluteWallPart([440], name: "Flute")
        let oboe = Self._absoluteWallPart([440, 450], name: "Oboe")
        let work = Work(content: .absoluteWall([flute, oboe]))
        let context = Work.ConvertContext.default.keyMatching(.within(Ratio(cents: 5)))

        #expect(throws: Work.Error.unconvertiblePitch(partID: oboe.partID)) {
            try work.convert(timeBasis: .wall,
                             pitchNotation: .standard,
                             context: context)
        }

        let converted = try #require(try work.convert(timeBasis: .wall,
                                                      pitchNotation: .standard,
                                                      context: context,
                                                      dropsUnconvertibleNotes: true))

        guard case let .standardWall(parts) = converted.content.cases
        else { Issue.record("Expected standard-wall content"); return }

        #expect(parts.map { $0.strands[0].noteTable.map(\.startPitch) } == [[.a4], [.a4]])
    }

    @Test
    func keyboardToAbsolute_partsConvertAsOnTheirOwn() throws {
        let horn = Self._keyboardBeatPart([.gSharp4], name: "Horn")
        let strings = Self._keyboardBeatPart(RespellFixture.eFlatContextPitches, from: 1, name: "Strings")
        let together = Work(content: .keyboardBeat([horn, strings], TempoMap(), MeterTable(), KeyTable()))
        let converted = try #require(try together.convert(timeBasis: .beat,
                                                          pitchNotation: .absolute))

        guard case let .absoluteBeat(parts, _, _, _) = converted.content.cases
        else { Issue.record("Expected absolute-beat content"); return }

        let expected = [horn, strings].map { part in
            part.strands[0].noteTable.map { pianoFrequency(of: $0.startPitch) }
        }

        #expect(parts.map { $0.strands[0].noteTable.map(\.startPitch) } == expected)
    }

    @Test
    func keyboardToStandard_companionsSteerTheSpelling() throws {
        let work = Work(content: .keyboardBeat([Self._keyboardBeatPart([.gSharp4], name: "Horn"),
                                                Self._keyboardBeatPart(RespellFixture.eFlatContextPitches, from: 1, name: "Strings")],
                                               TempoMap(),
                                               MeterTable(),
                                               KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .beat,
                                                      pitchNotation: .standard))

        //
        // Alone, the horn's one key would be G♯; alongside the strings' E♭ major, it's A♭.
        //
        #expect(RespellFixture.spelled([.gSharp4]) == [.gSharp4])
        #expect(try RespellFixture.pitches(converted, 0) == [.aFlat4])
        let spelledStrings = RespellFixture.spelled([.gSharp4] + RespellFixture.eFlatContextPitches).dropFirst()

        #expect(try RespellFixture.pitches(converted, 1) == Array(spelledStrings))
    }

    @Test
    func keyboardToStandard_matchesRespellingAlongsideEveryPart() throws {
        let sharps: [Pitch] = [.dSharp4, .g4, .aSharp4, .dSharp5]
        let horn: [Pitch] = [.gSharp4]
        let work = Work(content: .keyboardBeat([Self._keyboardBeatPart(sharps, name: "Clarinet"),
                                                Self._keyboardBeatPart(horn, name: "Horn")],
                                               TempoMap(),
                                               MeterTable(),
                                               KeyTable()))
        var converted = try #require(try work.convert(timeBasis: .beat,
                                                      pitchNotation: .standard))
        let merged = try RespellFixture.spelled(interleaving: sharps, with: horn)

        #expect(try RespellFixture.pitches(converted, 0) == merged.first)
        #expect(try RespellFixture.pitches(converted, 1) == merged.second)

        try converted.respell(scope: .all,
                              alongside: .all)

        #expect(try RespellFixture.pitches(converted, 0) == merged.first)
        #expect(try RespellFixture.pitches(converted, 1) == merged.second)
    }

    @Test
    func keyboardToStandard_strandsKeepTheirOwnNotes() throws {
        //
        // The piano's hands alternate through the E♭-major line, from beat 1; the horn's key
        // sounds at beat 0. All seven notes are spelled as one sequence.
        //
        let context = RespellFixture.eFlatContextPitches
        let leftHand = Self._keyboardBeatNotes(context.enumerated().filter { $0.offset.isMultiple(of: 2) }.map { (1 + $0.offset, $0.element) })
        let rightHand = Self._keyboardBeatNotes(context.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map { (1 + $0.offset, $0.element) })
        let work = Work(content: .keyboardBeat([Self._keyboardBeatPart([.gSharp4], name: "Horn"),
                                                Part(name: "Piano",
                                                     strands: [Strand(name: "RH", noteTable: rightHand),
                                                               Strand(name: "LH", noteTable: leftHand)])],
                                               TempoMap(),
                                               MeterTable(),
                                               KeyTable()))
        let converted = try #require(try work.convert(timeBasis: .beat,
                                                      pitchNotation: .standard))
        let spelledContext = Array(RespellFixture.spelled([.gSharp4] + context).dropFirst())

        #expect(try RespellFixture.pitches(converted, 0) == [.aFlat4])
        let evenPitches = spelledContext.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
        let oddPitches = spelledContext.enumerated().filter { !$0.offset.isMultiple(of: 2) }.map(\.element)

        #expect(try RespellFixture.pitches(converted, 1, strand: 0) == oddPitches)
        #expect(try RespellFixture.pitches(converted, 1, strand: 1) == evenPitches)
    }

    @Test
    func keyboardToStandard_wall_spellsAlongsideEveryPart() throws {
        let horn = Self._keyboardWallPart([(0, .gSharp4)], name: "Horn")
        let strings = Self._keyboardWallPart(RespellFixture.eFlatContextPitches.enumerated().map { (1 + $0.offset, $0.element) },
                                             name: "Strings")
        let converted = try #require(try Work(content: .keyboardWall([horn, strings])).convert(timeBasis: .wall,
                                                                                               pitchNotation: .standard))

        guard case let .standardWall(parts) = converted.content.cases
        else { Issue.record("Expected standard-wall content"); return }

        #expect(parts[0].strands[0].noteTable.map(\.startPitch) == [.aFlat4])
    }

    // MARK: Private Type Methods

    private static func _absoluteWallPart(_ frequencies: [Number],
                                          name: String) -> Part<WallTime, Frequency> {
        var table = NoteTable<WallTime, Frequency>()

        for (index, frequency) in frequencies.enumerated() {
            table.insert(attack: WallTime(UInt(index)), duration: 1, pitch: Frequency(frequency))
        }

        return Part(name: name, noteTable: table)
    }

    private static func _key(of pitch: Pitch) -> NoteNumber {
        StandardToKeyboardPitchConverter().convert(pitch).require()
    }

    private static func _keyboardBeatNotes(_ notes: [(Int, Pitch)]) -> NoteTable<BeatTime, NoteNumber> {
        var table = NoteTable<BeatTime, NoteNumber>()

        for (beat, pitch) in notes {
            table.insert(attack: beatTime(Number(beat)), duration: beats(1), pitch: _key(of: pitch))
        }

        return table
    }

    //
    // One key per beat, from `start`, for each pitch's 12-TET key.
    //
    private static func _keyboardBeatPart(_ pitches: [Pitch],
                                          from start: Int = 0,
                                          name: String) -> Part<BeatTime, NoteNumber> {
        Part(name: name,
             noteTable: _keyboardBeatNotes(pitches.enumerated().map { (start + $0.offset, $0.element) }))
    }

    private static func _keyboardWallPart(_ notes: [(Int, Pitch)],
                                          name: String) -> Part<WallTime, NoteNumber> {
        var table = NoteTable<WallTime, NoteNumber>()

        for (second, pitch) in notes {
            table.insert(attack: WallTime(UInt(second)), duration: 1, pitch: _key(of: pitch))
        }

        return Part(name: name, noteTable: table)
    }
}
