// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiSexp
import XestiTools

// swiftlint:disable file_length

func absoluteWallNoteEvents(of template: Template) throws -> [NoteEvent<WallTime, Frequency>] {
    guard case let .absoluteWall(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteEvents(#require(model.chains.chain(for: .joint)).states).sorted { $0.duration < $1.duration }
}

// A note of each frequency, one per second from 0, as a part named `name`.
func absoluteWallPart(_ frequencies: [Number],
                      name: String) -> Part<WallTime, Frequency> {
    var table = NoteTable<WallTime, Frequency>()

    for (index, frequency) in frequencies.enumerated() {
        table.insert(attack: WallTime(UInt(index)), duration: 1, pitch: Frequency(frequency))
    }

    return Part(name: name, noteTable: table)
}

func absoluteWallPitches(of work: Work?) throws -> [Frequency] {
    guard case let .absoluteWall(parts, _) = try #require(work).content.cases
    else { Issue.record("Expected absolute-wall content"); return [] }

    return try #require(parts.first).strands[0].noteTable.map(\.startPitch)
}

func allNoteIDs(_ work: Work) -> Set<NoteID> {
    Set(work.content.body.noteIDs)
}

func allNoteIDs(of part: Part<BeatTime, Pitch>) -> Set<NoteID> {
    Set(part.strands.flatMap { $0.noteTable.map(\.noteID) })
}

func allStrandIDs(of work: Work) -> [StrandID] {
    work.content.body.strandIDs
}

func analyzeAddingTemplate(_ work: Work,
                           states: Template.AnalysisOptions.StateRecipe = .exact,
                           variants: Template.AnalysisOptions.Variants = .none) throws -> Template {
    try Template.analyzeNoteEvents(in: work,
                                   scope: .all,
                                   options: .init(maximumOrder: 2,
                                                  states: states,
                                                  variants: variants),
                                   name: "Test")
}

func analyzeMixTemplate(_ work: Work,
                        maximumOrder: Int = 1,
                        states: Template.AnalysisOptions.StateRecipe = .exact) throws -> Template {
    try Template.analyzeNoteEvents(in: work,
                                   scope: .all,
                                   options: .init(maximumOrder: maximumOrder,
                                                  states: states),
                                   name: work.name)
}

func analyzePhraseTemplate(_ work: Work,
                           maximumOrder: Int = 2,
                           states: Template.AnalysisOptions.StateRecipe = .exact) throws -> Template {
    try Template.analyzeNoteEvents(in: work,
                                   scope: .all,
                                   options: .init(maximumOrder: maximumOrder,
                                                  states: states),
                                   name: "Test")
}

func analyzeRecipeTemplate(_ work: Work,
                           pitch: Template.AnalysisOptions.StateRecipe.PitchFeature = .absolute,
                           duration: Template.AnalysisOptions.StateRecipe.DurationFeature = .absolute) throws -> Template {
    try Template.analyzeNoteEvents(in: work,
                                   scope: .all,
                                   options: .init(maximumOrder: 1,
                                                  states: .init(pitch: pitch,
                                                                duration: duration)),
                                   name: "Test")
}

func analyzeRestSplitTune(restSplit: Template.AnalysisOptions.RestSplit?,
                          states: Template.AnalysisOptions.StateRecipe = .exact,
                          variants: Template.AnalysisOptions.Variants = .none) throws -> Template {
    try Template.analyzeNoteEvents(in: makeRestSplitTune(),
                                   scope: .all,
                                   options: .init(maximumOrder: 2,
                                                  states: states,
                                                  variants: variants,
                                                  restSplit: restSplit),
                                   name: "Test")
}

func analyzeSeparatedTemplate(_ work: Work,
                              pitch: Template.AnalysisOptions.StateRecipe.PitchFeature = .absolute,
                              duration: Template.AnalysisOptions.StateRecipe.DurationFeature = .absolute) throws -> Template {
    try Template.analyzeNoteEvents(in: work,
                                   scope: .all,
                                   options: .init(maximumOrder: 1,
                                                  states: .init(pitch: pitch,
                                                                duration: duration,
                                                                separatesPitchAndDuration: true)),
                                   name: "Test")
}

func analyzeVariantsTemplate(_ work: Work,
                             states: Template.AnalysisOptions.StateRecipe = .exact,
                             variants: Template.AnalysisOptions.Variants = .none) throws -> Template {
    try Template.analyzeNoteEvents(in: work,
                                   scope: .all,
                                   options: .init(maximumOrder: 1,
                                                  states: states,
                                                  variants: variants),
                                   name: "Test")
}

func ascending(_ interval: Interval) -> Template.AnalysisOptions.Transposition {
    .interval(DirectedInterval(interval: interval,
                               direction: .ascending))
}

func ascending(_ semitones: UInt) -> Template.AnalysisOptions.Transposition {
    // swiftlint:disable:next force_unwrapping
    .noteDistance(DirectedInterval(interval: NoteDistance(uintValue: semitones)!,
                                   direction: .ascending))
}

func assembleNoteTable(_ noteEvents: [NoteEvent<BeatTime, Pitch>]) -> NoteTable<BeatTime, Pitch> {
    var assembler = NoteTable<BeatTime, Pitch>.Assembler(noteEvents: noteEvents)

    return assembler.assembleNoteTable()
}

func beatOffset(_ value: Number,
                _ direction: TimeDirection) -> DirectedDuration<BeatDuration> {
    DirectedDuration(duration: beats(value),
                     direction: direction)
}

func beatPart(_ work: Work,
              _ partID: PartID) throws -> Part<BeatTime, Pitch> {
    try #require(work.part(partID, as: Part<BeatTime, Pitch>.self))
}

// A rendering clock for a beat work at ♩ = 60.
func beatRenderingClock(meterTable: MeterTable = MeterTable(),
                        keyTable: KeyTable<BeatTime> = KeyTable()) -> RenderingClock {
    RenderingClock(tempoMap: TempoMap(defaultTempo: Tempo(60)),
                   meterTable: meterTable,
                   keyTable: keyTable)
}

func beats(_ value: Number) -> BeatDuration {
    // swiftlint:disable:next force_unwrapping
    BeatDuration(numberValue: value)!
}

func beatTime(_ value: Number) -> BeatTime {
    // swiftlint:disable:next force_unwrapping
    BeatTime(numberValue: value)!
}

func beginCount(of template: Template,
                _ role: Template.ChainRole) throws -> UInt {
    try #require(template.accept(BeginCountVisitor(role: role)))
}

func blendOptions(with other: Template,
                  weight: Double = 0.4,
                  stopsAtEnd: Bool = false) -> Template.AnyGenerationOptions {
    .standardBeat(StandardBeatOptions(length: .noteCount(30),
                                      stopsAtEnd: stopsAtEnd,
                                      templateMix: .blend([.init(template: .init(other), weight: weight)])))
}

//
// The start pitches of the notes in `table` that carry a breath mark, lowest first.
//
func breathMarkPitches(_ table: NoteTable<BeatTime, Pitch>) -> [Pitch] {
    table.filter { $0.extras?.contains(.breathMark) ?? false }.map(\.startPitch).sorted()
}

// A C4 at 0, lasting a beat, with `ornamentation`.
func c4Table(_ ornamentation: BeatNotes.Ornamentation) throws -> BeatNotes {
    var table = BeatNotes()

    try table.insert(attack: 0, duration: 1, pitch: .c4, ornamentation: ornamentation)

    return table
}

func caseName(_ cases: Work.Content.Cases) -> String {
    switch cases {
    case .absoluteBeat:
        "absoluteBeat"

    case .absoluteWall:
        "absoluteWall"

    case .keyboardBeat:
        "keyboardBeat"

    case .keyboardWall:
        "keyboardWall"

    case .standardBeat:
        "standardBeat"

    case .standardWall:
        "standardWall"
    }
}

// `value` encoded to JSON and decoded back.
func codingRoundTrip<Value: Codable>(_ value: Value) throws -> Value {
    try JSONDecoder().decode(Value.self, from: JSONEncoder().encode(value))
}

// `json` decoded as `Value`.
func decodeJSON<Value: Decodable>(_ type: Value.Type,
                                  _ json: String) throws -> Value {
    try JSONDecoder().decode(type, from: Data(json.utf8))
}

func decodeWork(fromJSONObject object: [String: Any]) throws {
    _ = try JSONDecoder().decode(Work.self, from: JSONSerialization.data(withJSONObject: object))
}

func descending(_ interval: Interval) -> Template.AnalysisOptions.Transposition {
    .interval(DirectedInterval(interval: interval,
                               direction: .descending))
}

func descending(_ semitones: UInt) -> Template.AnalysisOptions.Transposition {
    // swiftlint:disable:next force_unwrapping
    .noteDistance(DirectedInterval(interval: NoteDistance(uintValue: semitones)!,
                                   direction: .descending))
}

// A beat-to-beat fermata converter that doubles every length.
func doublingFermataConverter() -> FermataConverter<BeatTime, BeatTime> {
    FermataConverter { beats($0.numberValue * 2) }
}

func dynamicTime(of entryID: EntryID,
                 in part: Part<BeatTime, Pitch>) -> BeatTime? {
    part.dynamicMap.first { $0.entryID == entryID }?.time
}

func earlier(_ value: Number) -> DirectedDuration<BeatDuration> {
    DirectedDuration(duration: beats(value), direction: .backward)
}

func emptyWork() -> Work {
    Work(content: .empty(timeBasis: .beat, pitchNotation: .standard))
}

// `value` encoded to JSON with sorted keys, as text.
func encodedJSON(_ value: some Encodable) throws -> String {
    let encoder = JSONEncoder()

    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

    return try #require(String(bytes: encoder.encode(value), encoding: .utf8))
}

func endCount(of template: Template,
              _ role: Template.ChainRole) throws -> UInt {
    var count: UInt = 0

    try standardBeatChain(of: template, role).forEach { transition in
        //
        // Order-1 contexts only, so that each sequence's end counts once.
        //
        if case .end = transition.target, case let .states(states) = transition.source, states.count == 1 {
            count += transition.weight
        }
    }

    return count
}

func endTime(of noteEvents: some Sequence<NoteEvent<BeatTime, Pitch>>) -> BeatTime {
    noteEvents.reduce(BeatTime.zero) { time, noteEvent in
        time.moved(by: DirectedDuration(duration: noteEvent.duration,
                                        direction: .forward)) ?? time
    }
}

//
// Every beat time at or after `shift` (which the original grid covers) keeps its beat and
// offset when moved by `shift`. Bar numbers may change, as the pickup does.
//
func expectBeatsKept(from original: MeterTable,
                     to moved: MeterTable,
                     by shift: BeatDuration,
                     earlier: Bool = false,
                     sourceLocation: SourceLocation = #_sourceLocation) {
    for tick in 0..<480 {
        let time = beatTime(frac(tick, 96))

        if earlier {
            guard time >= .zero + shift
            else { continue }

            let before = original.position(at: time)
            let after = moved.position(at: time - shift)

            #expect(before?.beat == after?.beat, sourceLocation: sourceLocation)
            #expect(before?.offset == after?.offset, sourceLocation: sourceLocation)
        } else {
            guard let before = original.position(at: time)
            else { continue }

            let after = moved.position(at: time + shift)

            #expect(before.beat == after?.beat, sourceLocation: sourceLocation)
            #expect(before.offset == after?.offset, sourceLocation: sourceLocation)
        }
    }
}

//
// Checks that the pinned encoding of `kind` decodes, and encodes back to exactly the same text.
// With `IVOR_GOLDEN_OUTPUT` set to a directory, writes `built()`'s encoding there (as
// `<kind>.sexp`) instead.
//
func expectGoldenEncoding(_ kind: WorkGoldenFixture.Kind,
                          built: () throws -> Work) throws {
    if let directory = ProcessInfo.processInfo.environment["IVOR_GOLDEN_OUTPUT"] {
        let url = URL(fileURLWithPath: directory).appendingPathComponent("\(kind.rawValue).sexp")

        try SexpEncoder().encode(built()).write(to: url)

        return
    }

    let pinned = WorkGoldenFixture.golden(for: kind)
    let work = try SexpDecoder().decode(Work.self,
                                        from: Data(pinned.utf8))
    let encoded = try #require(String(data: SexpEncoder().encode(work),
                                      encoding: .utf8))

    #expect(encoded == pinned)
}

//
// Every beat time at or after `anchor` keeps its bar and beat once stretched, and its offset
// scales with it.
//
func expectPositionsKept(from original: MeterTable,
                         to scaled: MeterTable,
                         factor: Number,
                         anchor: BeatTime,
                         sourceLocation: SourceLocation = #_sourceLocation) {
    for tick in 0..<480 {
        let time = beatTime(frac(tick, 96))

        guard time >= anchor,
              let before = original.position(at: time)
        else { continue }

        let after = scaled.position(at: anchor + (time - anchor) * factor)

        #expect(after?.bar == before.bar, sourceLocation: sourceLocation)
        #expect(after?.beat == before.beat, sourceLocation: sourceLocation)
        #expect(after?.offset == before.offset * factor, sourceLocation: sourceLocation)
    }
}

func expectSameBarlines(_ table1: MeterTable,
                        _ table2: MeterTable,
                        from start: BeatTime,
                        to end: BeatTime,
                        sourceLocation: SourceLocation = #_sourceLocation) {
    let barlines1 = table1.bars(overlapping: start..<end).map(\.range.lowerBound).filter { $0 >= start }
    let barlines2 = table2.bars(overlapping: start..<end).map(\.range.lowerBound).filter { $0 >= start }

    #expect(barlines1 == barlines2, sourceLocation: sourceLocation)
}

func expectSameWallTimes(_ lhs: Work,
                         _ rhs: Work,
                         sourceLocation: SourceLocation = #_sourceLocation) throws {
    let lhsTimes = try wallAttacks(of: lhs)
    let rhsTimes = try wallAttacks(of: rhs)

    #expect(lhsTimes.count == rhsTimes.count, sourceLocation: sourceLocation)

    //
    // Wall times are kept in microseconds, so allow for a rounding step either way.
    //
    for (lhsTime, rhsTime) in zip(lhsTimes, rhsTimes) {
        #expect(abs(lhsTime - rhsTime) < 2e-6, "\(lhsTimes) ≠ \(rhsTimes)", sourceLocation: sourceLocation)
    }
}

//
// The contents of the file at `path` in a saved project's unzipped `root`.
//
func extraValues(_ extra: Extra,
                 in extras: Extras?) -> [Extra.AssociatedValue]? {
    extras?.elements.first { $0.name == extra.name }?.values
}

//
// A trill a twelfth apart, so a quarter note sounds main, partner, main.
//
func fastTrill() throws -> BeatNotes.Ornament {
    try ornament(.trill,
                 .step(.above, written: nil),
                 BeatNotes.OrnamentExecution(rate: .noteValue(positiveBeats(1, 12))))
}

func fermataMark(_ span: BeatDuration) -> Mark<BeatTime> {
    // swiftlint:disable:next force_unwrapping
    .fermata(Fermata(), span: PositiveDuration(span)!)
}

func fermataStretch(_ value: Number) -> FermataStretch {
    // swiftlint:disable:next force_unwrapping
    FermataStretch(numberValue: value)!
}

func fileContents(of root: FileWrapper,
                  _ path: [String]) throws -> Data {
    let directory = try #require(root.fileWrappers?[path[0]])
    let file = try #require(directory.fileWrappers?[path[1]])

    return try #require(file.regularFileContents)
}

func firstAbsolutePartID(of work: Work) throws -> PartID {
    guard case let .absoluteWall(parts, _) = work.content.cases
    else { Issue.record("Expected absolute-wall content"); return PartID() }

    return try #require(parts.first).partID
}

func firstBeatPart(of work: Work) throws -> Part<BeatTime, Pitch> {
    try #require(work.part(work.partIDs[0], as: Part<BeatTime, Pitch>.self))
}

func firstID(of table: MeterTable) throws -> EntryID {
    try #require(table.first).entryID
}

//
// The ID of `part`'s first note of this pitch, in any strand, or `nil` if it has none.
//
func firstNoteID(of pitch: Pitch,
                 in part: Part<BeatTime, Pitch>) -> NoteID? {
    part.strands.lazy.compactMap { $0.noteTable.first { $0.startPitch == pitch }?.noteID }.first
}

func firstNoteSB(_ pitch: Pitch,
                 in part: Part<BeatTime, Pitch>) -> NoteTable<BeatTime, Pitch>.Note? {
    part.strands[0].noteTable.first { $0.startPitch == pitch }
}

// A meter table of 4/4 from time 0.
func fourFourMeterTable() throws -> MeterTable {
    var meterTable = MeterTable()

    try meterTable.insert(beatTime: beatTime(0), meter: #require(Meter(plain: "4/4")))

    return meterTable
}

func frac(_ numerator: Int,
          _ denominator: Int) -> Number {
    Number(numerator: numerator, denominator: denominator)
}

func fullInterpretationRules() -> InterpretationRules {
    InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat,
                                          unslashedPlacement: .onBeat,
                                          maximumShare: proportion(1, 2),
                                          perNote: positiveSeconds(1, 25)),
                        trill: OrnamentRules(startNote: .partner,
                                             partnerRule: .diatonic,
                                             rate: notesPerSecond(12),
                                             extent: .span(proportion(3, 4))),
                        mordent: OrnamentRules(extent: .count(AlternationCount(2))),
                        tremolo: OrnamentRules(rate: notesPerSecond(16)),
                        arpeggio: ArpeggioRules(direction: .down,
                                                anchor: .lastOnBeat,
                                                spread: .perTone(positiveSeconds(1, 20))),
                        fermata: FermataRules(holds: [.short: .stretch(fermataStretch(frac(3, 2)))],
                                              pauseAfter: positiveSeconds(1, 2)),
                        caesura: positiveSeconds(2))
}

// Every slot filled, with a written duration in each but the figure after.
func fullOrnamentation() throws -> BeatNotes.Ornamentation {
    try BeatNotes.Ornamentation(graceBefore: graceFigure(["D5"], length: positiveBeats(1, 16)),
                                graceAfter: graceFigure(["B4", "C5"], execution: BeatNotes.GraceExecution(fromMain: .share(proportion(1, 4)))),
                                ornament: ornament(.trill,
                                                   .step(.above, written: nil),
                                                   BeatNotes.OrnamentExecution(rate: .noteValue(positiveBeats(1, 32)))),
                                arpeggio: BeatNotes.Arpeggio(group: 1,
                                                             execution: BeatNotes.ArpeggioExecution(spread: .perTone(positiveBeats(1, 64)))),
                                fermata: Fermata(shape: .long,
                                                 execution: FermataExecution(hold: .added(positiveBeats(1, 4)))))
}

// A grace event of these pitches, which must be valid.
func graceEvent(_ pitches: [Pitch],
                length: PositiveDuration<BeatDuration>? = nil,
                execution: BeatNotes.GraceExecution? = nil) throws -> BeatNotes.GraceFigure.Event {
    try #require(BeatNotes.GraceFigure.Event(pitches: pitches,
                                             length: length,
                                             execution: execution))
}

// A grace figure of one event per pitch, each with this length.
func graceFigure(_ pitches: [Pitch],
                 length: PositiveDuration<BeatDuration>? = nil,
                 isSlashed: Bool = false,
                 isTiedToMainNote: Bool = false,
                 execution: BeatNotes.GraceExecution? = nil) throws -> BeatNotes.GraceFigure {
    try #require(BeatNotes.GraceFigure(events: pitches.map { try graceEvent([$0], length: length) },
                                       isSlashed: isSlashed,
                                       isTiedToMainNote: isTiedToMainNote,
                                       execution: execution))
}

//
// The harp pedal issues of a part with no notes and two entries: all natural at 0, then these
// changes (in harp notation, such as "F♯ B♭") at 1.
//
func harpChangeIssues(_ changes: String) throws -> [Work.HarpPedalIssue] {
    try harpIssues(harpPart([], entries: [(0, ""), (1, changes)]))
}

//
// The ID of `part`'s harp pedal entry at this time.
//
func harpEntryID(at time: Number,
                 in part: Part<BeatTime, Pitch>) throws -> EntryID {
    try #require(part.harpPedals.first { $0.time == beatTime(time) }?.entryID)
}

//
// The kinds of the harp pedal issues of the first part of `work`.
//
func harpIssueKinds(_ work: Work) throws -> Set<Work.HarpPedalIssue.Kind> {
    try Set(work.harpPedalIssues(partID: work.partIDs[0]).map(\.kind))
}

//
// The harp pedal issues of `part`, alone in a standard beat work at this tempo (♩ = 60 by
// default, so a quarter note lasts a second).
//
func harpIssues(_ part: Part<BeatTime, Pitch>,
                tempo: UInt = 60,
                rules: HarpPedalRules = HarpPedalRules(),
                interpretationRules: InterpretationRules? = nil) throws -> [Work.HarpPedalIssue] {
    let work = Work(content: .standardBeat([part], TempoMap(defaultTempo: Tempo(tempo)), MeterTable(), KeyTable()),
                    interpretationRules: interpretationRules)

    return try work.harpPedalIssues(partID: part.partID, rules: rules)
}

//
// The ID of `part`'s first note of this pitch, in any strand.
//
func harpNoteID(_ pitch: Pitch,
                in part: Part<BeatTime, Pitch>) throws -> NoteID {
    let noteIDs = part.strands.compactMap { $0.noteTable.first { $0.startPitch == pitch }?.noteID }

    return try #require(noteIDs.first)
}

//
// A standard beat harp part of these notes with these harp pedal entries: each entry's
// changes (in harp notation, such as "F♯ B♭"), applied to the setting before it, starting from
// all natural. An empty string keeps the setting before (all natural for the first entry).
//
func harpPart(_ notes: [WrittenNote],
              entries: [(time: Number, changes: String)]) throws -> Part<BeatTime, Pitch> {
    var part = try renderingPart(notes)
    var pedals = HarpPedals.allNatural

    for entry in entries {
        if !entry.changes.isEmpty {
            pedals = try pedals.applying(HarpPedals.Changes(parsing: entry.changes))
        }

        part.harpPedals.insert(time: beatTime(entry.time), pedals: pedals)
    }

    return part
}

//
// A standard beat work at ♩ = 60 of one harp part of these notes and harp pedal entries (see
// `harpPart`), in the key of so many fifths if given.
//
func harpWork(_ notes: [WrittenNote],
              entries: [(time: Number, changes: String)] = [(0, "")],
              fifths: Int? = nil) throws -> Work {
    let part = try harpPart(notes, entries: entries)
    let keyTable = try fifths.map { try makeKeyTable([(0, $0)]) } ?? KeyTable()

    return Work(content: .standardBeat([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), keyTable))
}

func hasJointState(in template: Template,
                   where predicate: (StandardBeatState) -> Bool) throws -> Bool {
    var found = false

    try standardBeatChain(of: template, .joint).forEach { transition in
        if case let .state(state) = transition.target, predicate(state) {
            found = true
        }
    }

    return found
}

//
// What each note of a rendered work plays with: its instrument's name, dynamic, pan and sustain
// pedal, at its attack.
//
func heardNotes(_ work: Work) throws -> [[String]] {
    try work.partIDs.map { partID in
        let part = try beatPart(work, partID)

        return part.strands.flatMap { strand in
            strand.noteTable.map { note in
                let instrument = work.instrument(in: part, strand: strand, at: note.attack)
                let dynamic = part.dynamicMap(for: strand)[note.attack]
                let pedal = part.pedals[.sustain]?[note.attack]

                return "\(instrument.name) \(dynamic) \(part.panMap[note.attack]) \(pedal ?? .up)"
            }
        }
    }
}

//
// A fixed instrument ID spelled from `name`, so tests can name the same definition everywhere.
//
func instrumentID(_ name: String) -> InstrumentID {
    let digits = String(name.filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(22))

    return InstrumentID(uncheckedStringValue: "I$" + digits + String(repeating: "0", count: 22 - digits.count))
}

// Whether a dynamic's level agrees with `level` to within a millionth.
func isClose(_ dynamic: Dynamic,
             _ level: Double) -> Bool {
    abs(dynamic.doubleValue - level) < 1e-6
}

// Whether two numbers agree to within a millionth, for times that pass through a tempo map's
// rounded seconds.
func isClose(_ lhs: Number,
             _ rhs: Number) -> Bool {
    abs((lhs - rhs).doubleValue) < 1e-6
}

func jointNoteEvents(of template: Template) throws -> [NoteEvent<BeatTime, Pitch>] {
    guard case let .standardBeat(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteEvents(#require(model.chains.chain(for: .joint)).states)
}

func key(_ fifths: Int,
         _ mode: Key.Mode? = nil) -> Key {
    // swiftlint:disable:next force_unwrapping
    Key.diatonic(fifths: fifths, mode: mode)!
}

// A beat-long key at each beat, for each pitch's 12-TET key.
func keyboardBeatNotes(_ notes: [(Int, Pitch)]) -> NoteTable<BeatTime, NoteNumber> {
    var table = NoteTable<BeatTime, NoteNumber>()

    for (beat, pitch) in notes {
        table.insert(attack: beatTime(Number(beat)), duration: beats(1), pitch: keyboardKey(of: pitch))
    }

    return table
}

// One key per beat, from `start`, for each pitch's 12-TET key.
func keyboardBeatPart(_ pitches: [Pitch],
                      from start: Int = 0,
                      name: String) -> Part<BeatTime, NoteNumber> {
    Part(name: name,
         noteTable: keyboardBeatNotes(pitches.enumerated().map { (start + $0.offset, $0.element) }))
}

// A middle C (60) at 0, lasting a beat, with a figure of one grace note before it.
func keyboardGraceTable(grace: UInt) throws -> NoteTable<BeatTime, NoteNumber> {
    let gracePitch = try #require(NoteNumber(uintValue: grace))
    let event = try #require(NoteTable<BeatTime, NoteNumber>.GraceFigure.Event(pitches: [gracePitch]))
    let figure = try #require(NoteTable<BeatTime, NoteNumber>.GraceFigure(events: [event]))
    let middleC = try #require(NoteNumber(uintValue: 60))
    var table = NoteTable<BeatTime, NoteNumber>()

    try table.insert(attack: 0,
                     duration: 1,
                     pitch: middleC,
                     ornamentation: .init(graceBefore: figure))

    return table
}

// The 12-TET key of `pitch`.
func keyboardKey(of pitch: Pitch) -> NoteNumber {
    StandardToKeyboardPitchConverter().convert(pitch).require()
}

// A key-detection segment of (note number, weight) pairs, added in order.
func keyboardSegment(_ weights: [(UInt, Double)]) -> KeyDetector.Segment<NoteNumber> {
    var segment = KeyDetector.Segment<NoteNumber>()

    for (number, weight) in weights {
        segment.add(NoteNumber(uintValue: number).require(),
                    weight: weight)
    }

    return segment
}

func keyboardWallNotes(of work: Work) throws -> [NoteTable<WallTime, NoteNumber>.Note] {
    guard case let .keyboardWall(parts, _) = work.content.cases
    else { throw Work.Error.unsupportedStandardConversion }

    return try Array(#require(parts.first).strands[0].noteTable)
}

// A second-long key at each second, for each pitch's 12-TET key.
func keyboardWallPart(_ notes: [(Int, Pitch)],
                      name: String) -> Part<WallTime, NoteNumber> {
    var table = NoteTable<WallTime, NoteNumber>()

    for (second, pitch) in notes {
        table.insert(attack: WallTime(UInt(second)), duration: 1, pitch: keyboardKey(of: pitch))
    }

    return Part(name: name, noteTable: table)
}

func keyboardWallPitches(of work: Work?) throws -> [NoteNumber] {
    guard case let .keyboardWall(parts, _) = try #require(work).content.cases
    else { Issue.record("Expected keyboard-wall content"); return [] }

    return try #require(parts.first).strands[0].noteTable.map(\.startPitch)
}

func lastID(of table: MeterTable) throws -> EntryID {
    try #require(table.last).entryID
}

func later(_ value: Number) -> DirectedDuration<BeatDuration> {
    DirectedDuration(duration: beats(value), direction: .forward)
}

func laterWall(_ milliseconds: UInt) -> DirectedDuration<WallDuration> {
    DirectedDuration(duration: wallDuration(milliseconds),
                     direction: milliseconds == 0 ? .same : .forward)
}

// An acciaccatura before the beat on a C4 at 0, in 4/4 with this pickup.
func leadInRendering(pickup: Number?) throws -> Work.Rendering {
    var meterTable = MeterTable()

    try meterTable.insert(beatTime: 0, meter: #require(Meter(plain: "4/4")))

    if let pickup {
        try meterTable.setPickup(beats(pickup))
    }

    let part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, BeatNotes.Ornamentation(graceBefore: graceFigure([.d4], isSlashed: true)))])

    return try renderingWork([part],
                             meterTable: meterTable,
                             rules: InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat))).rendered()
}

func longFermataMark(_ span: BeatDuration) -> Mark<BeatTime> {
    // swiftlint:disable:next force_unwrapping
    .fermata(Fermata(shape: .long), span: PositiveDuration(span)!)
}

func lowerMordentOrnamentation(written: Pitch?) throws -> BeatNotes.Ornamentation {
    try BeatNotes.Ornamentation(ornament: ornament(.mordent, .step(.below, written: written)))
}

// `count` bars of 4/4 of the major scale on `tonic` (semitones above C4), as (semitone,
// whole notes): tonic, third and fifth held longest.
func majorScaleBars(tonic: Int,
                    count: Int) -> [(Int, Number)] {
    let bar: [(Int, Number)] = [(0, Number(1) / 4),
                                (4, Number(1) / 8),
                                (7, Number(1) / 4),
                                (2, Number(1) / 16),
                                (5, Number(1) / 16),
                                (9, Number(1) / 16),
                                (11, Number(1) / 16),
                                (12, Number(1) / 8)]

    return Array(repeating: bar.map { (tonic + $0, $1) }, count: count).flatMap(\.self)
}

func makeAbsoluteKeyWork() throws -> Work {
    var part = Part<BeatTime, Frequency>(name: "Sine")

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: 440)

    return try Work(content: .absoluteBeat([part], TempoMap(), MeterTable(), makeKeyTable([(0, 2)])))
}

func makeAbsoluteWallWork(_ notes: [(UInt, UInt, [Double])]) throws -> Work {
    var noteTable = NoteTable<WallTime, Frequency>()

    for (attack, duration, frequencies) in notes {
        for frequency in frequencies {
            try noteTable.insert(attack: wallTime(attack),
                                 duration: wallDuration(duration),
                                 pitch: #require(Frequency(numberValue: Number(floatLiteral: frequency))))
        }
    }

    return Work(content: .absoluteWall([Part(name: "Violin", noteTable: noteTable)], KeyTable()))
}

func makeAssignment(program: Int,
                    channel: Int? = nil) throws -> PatchTable.Assignment {
    let patch = try #require(Patch(.generalMIDI1(program: program)))

    return try #require(PatchTable.Assignment(patch: patch,
                                              channel: channel))
}

func makeBar(number: Int) -> MeterTable.Bar {
    MeterTable.Bar(number: number,
                   range: 0..<1,
                   meter: meter("4/4"),
                   isPickup: false,
                   isShort: false,
                   beatStarts: [0])
}

//
// A melody with repeated notes, so the chain branches, and a rest.
//
func makeBranchingTemplate(maximumOrder: Int = 1) throws -> Template {
    let pitches: [Pitch?] = [.c4, .d4, .e4, .c4, .e4, nil, .d4, .c4, .d4, .e4, .f4, .e4, .d4, .c4]
    var rawNotes: [(attack: BeatTime, duration: BeatDuration, pitch: Pitch)] = []

    for (index, pitch) in pitches.enumerated() {
        if let pitch {
            rawNotes.append((BeatTime(integerLiteral: Int64(index)), 1, pitch))
        }
    }

    let markovChain = try #require(MarkovChain<Template.State<BeatTime, Pitch>>(maximumOrder: maximumOrder))

    markovChain.analyzer().analyze(sequence: makeExactStates(makeNoteTableSB(rawNotes).extractNoteEvents()))

    return Template(name: "Melody",
                    content: .standardBeat(Template.Model(chains: .joint(markovChain))))
}

//
// One C4 after another, each at the given attack and duration in milliseconds.
//
func makeC4WallWork(_ notes: [(UInt, UInt)]) -> Work {
    var noteTable = NoteTable<WallTime, Pitch>()

    for (attack, duration) in notes {
        noteTable.insert(attack: wallTime(attack),
                         duration: wallDuration(duration),
                         pitch: .c4)
    }

    return Work(content: .standardWall([Part(name: "Flute", noteTable: noteTable)], KeyTable()))
}

//
// The states the exact recipe makes of `noteEvents`, for training a chain directly.
//
func makeChannelExtras(_ channel: Int) -> Extras {
    Extras(elements: [Extra(name: Extra.midiChannel.name,
                            values: [.int(channel)])])
}

func makeExactStates<T, P>(_ noteEvents: [NoteEvent<T, P>]) -> [Template.State<T, P>] where T.DurationType: TemplateDuration {
    noteEvents.map { noteEvent in
        Template.State(isRest: noteEvent.tiedPitches.isEmpty,
                       duration: .absolute(noteEvent.duration),
                       pitches: noteEvent.tiedPitches.isEmpty ? nil : .absolute(noteEvent.tiedPitches.map {
                           Template.Tone(value: $0.pitch,
                                         startsTie: $0.startsTie,
                                         endsTie: $0.endsTie)
                       }))
    }
}

//
// A pedaler for `notes`, alone in a standard beat part at ♩ = 60 (so a whole note lasts 4 s),
// with every attack and release at or after `from` a candidate, and no beat stronger than
// another unless `beatStrength` says so.
//
func makeHarpPedaler(_ notes: [WrittenNote],
                     start: HarpPedals = .allNatural,
                     from: Number? = nil,
                     rules: HarpPedalRules = HarpPedalRules(),
                     beatStrength: @escaping (BeatTime) -> Int = { _ in 0 }) throws -> HarpPedaler<BeatTime> {
    let part = try renderingPart(notes)
    let fromTime = from.map { beatTime($0) }
    var attackTimes: Set<Number> = []
    var times: Set<BeatTime> = []
    var writtenAttacks: [NoteID: BeatTime] = [:]

    for strand in part.strands {
        for note in strand.noteTable {
            attackTimes.insert(note.attack.number)
            times.insert(note.attack)
            times.insert(note.release)
            writtenAttacks[note.noteID] = note.attack
        }
    }

    let candidates = times.filter { time in fromTime.map { time >= $0 } ?? true }
        .sorted()
        .map { (time: $0, seconds: 4 * $0.number) }

    return try HarpPedaler(notes: tracedNotes(part),
                           writtenAttacks: writtenAttacks,
                           noteSeconds: { 4 * $0.number },
                           candidates: candidates,
                           attackTimes: attackTimes,
                           start: start,
                           from: fromTime,
                           previousChanges: [:],
                           beatStrength: beatStrength,
                           muffles: RenderedHarpMuffles(part.harpMuffles) { 4 * $0.number },
                           rules: rules)
}

//
// One part whose table leaves a gap before 1, plays the flute from 1, returns to the default at 2
// and plays the oboe from 3. The work holds every fixture instrument, Vanilla the default.
//
func makeInstrumentGapWork() -> Work {
    var part = Part<BeatTime, Pitch>(name: "Winds")

    part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)
    part.instrumentTable.insert(time: 1, instrumentID: Fixtures.flute)
    part.instrumentTable.insert(time: 2, instrumentID: nil)
    part.instrumentTable.insert(time: 3, instrumentID: Fixtures.oboe)

    return Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()),
                instruments: Fixtures.instruments,
                defaultInstrumentID: Fixtures.vanilla)
}

//
// A definition named after each of `names`, under the ID `instrumentID(_:)` spells from it.
//
func makeInstruments(_ names: String...) -> [InstrumentID: Instrument] {
    var instruments: [InstrumentID: Instrument] = [:]

    for name in names {
        instruments[instrumentID(name)] = Instrument(name: name)
    }

    return instruments
}

func makeKeyboardBeatNotes(_ notes: [(Int, UInt)]) -> NoteTable<BeatTime, NoteNumber> {
    var table = NoteTable<BeatTime, NoteNumber>()

    for (attack, noteNumber) in notes {
        // swiftlint:disable:next force_unwrapping
        table.insert(attack: beatTime(Number(attack)), duration: 1, pitch: NoteNumber(uintValue: noteNumber)!)
    }

    return table
}

func makeKeyboardBeatWork(_ noteNumbers: [UInt]) -> Work {
    var noteTable = NoteTable<BeatTime, NoteNumber>()

    for (index, noteNumber) in noteNumbers.enumerated() {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: BeatTime(numberValue: Number(index))!,
                         duration: 1,
                         // swiftlint:disable:next force_unwrapping
                         pitch: NoteNumber(uintValue: noteNumber)!)
    }

    return Work(content: .keyboardBeat([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

// Notes one after another from `start`, as (semitone above C4, whole notes).
func makeKeyboardScaleNotes(_ music: [(Int, Number)],
                            from start: Number = 0) -> NoteTable<BeatTime, NoteNumber> {
    var notes = NoteTable<BeatTime, NoteNumber>()
    var time = start

    for (semitone, duration) in music {
        notes.insert(attack: beatTime(time),
                     duration: beats(duration),
                     pitch: NoteNumber(uintValue: UInt(60 + semitone)).require())

        time += duration
    }

    return notes
}

func makeKeyboardScalePart(_ music: [(Int, Number)],
                           from start: Number = 0,
                           name: String = "Flute") -> Part<BeatTime, NoteNumber> {
    Part(name: name,
         noteTable: makeKeyboardScaleNotes(music, from: start))
}

func makeKeyDetectionWork(_ parts: [Part<BeatTime, NoteNumber>],
                          meterTable: MeterTable = MeterTable(),
                          keyTable: KeyTable<BeatTime> = KeyTable()) -> Work {
    Work(content: .keyboardBeat(parts, TempoMap(), meterTable, keyTable))
}

// The plain source part's first attack is at 2.
func makeKeyedSourceWork(_ entries: [(Number, Int)]) throws -> Work {
    try Work(name: "Keyed",
             content: .standardBeat([makePlainSourcePart()], TempoMap(), MeterTable(), makeKeyTable(entries)))
}

func makeKeyTable(_ entries: [(Number, Int)]) throws -> KeyTable<BeatTime> {
    var table = KeyTable<BeatTime>()

    for (time, fifths) in entries {
        try table.insert(time: beatTime(time), key: key(fifths))
    }

    return table
}

func makeKeyWork(_ keyTable: KeyTable<BeatTime>,
                 pitches: [Pitch] = [.c4, .g4]) -> Work {
    var part = Part<BeatTime, Pitch>(name: "Piano")

    for (index, pitch) in pitches.enumerated() {
        part.strands[0].noteTable.insert(attack: beatTime(Number(index)), duration: 1, pitch: pitch)
    }

    return Work(content: .standardBeat([part], TempoMap(), MeterTable(), keyTable))
}

func makeLockedWorkSB() -> (work: Work, partID: PartID) {
    var part = Part<BeatTime, Pitch>(name: "Violin")

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

    var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))

    work.isLocked = true

    return (work, part.partID)
}

func makeMeteredSourceWork(_ meterTable: MeterTable) -> Work {
    Work(name: "Metered",
         content: .standardBeat([makePlainSourcePart()], TempoMap(), meterTable, KeyTable()))
}

func makeMeterTable(_ entries: [(Number, String)],
                    pickup: Number = 0) throws -> MeterTable {
    var table = MeterTable()

    for (time, plain) in entries {
        try table.insert(beatTime: beatTime(time), meter: meter(plain))
    }

    try table.setPickup(beats(pickup))

    return table
}

func makeMeterWork(meterTable: MeterTable,
                   tempoMap: TempoMap = TempoMap(),
                   notes attacks: [Number]) throws -> Work {
    var part = Part<BeatTime, Pitch>(name: "Piano")

    for attack in attacks {
        part.strands[0].noteTable.insert(attack: beatTime(attack), duration: beats(frac(1, 8)), pitch: .c4)
    }

    return Work(content: .standardBeat([part], tempoMap, meterTable, KeyTable()))
}

func makeNamedStandardBeatWork(_ name: String,
                               _ notes: [(Number, Number, Pitch)]) -> Work {
    var noteTable = NoteTable<BeatTime, Pitch>()

    for (attack, duration, pitch) in notes {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: BeatTime(numberValue: attack)!,
                         // swiftlint:disable:next force_unwrapping
                         duration: BeatDuration(numberValue: duration)!,
                         pitch: pitch)
    }

    return Work(name: name,
                content: .standardBeat([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

//
// The note events that exact `states` record, for checking what a chain learned.
//
func makeNoteEvents<T, P>(_ states: [Template.State<T, P>]) -> [NoteEvent<T, P>] where T.DurationType: TemplateDuration {
    states.compactMap { state in
        guard case let .absolute(duration) = state.duration
        else { return nil }

        guard case let .absolute(tones) = state.pitches
        else { return NoteEvent(tiedPitches: [], duration: duration) }

        let tiedPitches = tones.map {
            NoteEvent<T, P>.TiedPitch(pitch: $0.value,
                                      startsTie: $0.startsTie,
                                      endsTie: $0.endsTie)
        }

        return NoteEvent(tiedPitches: tiedPitches,
                         duration: duration)
    }
}

func makeNoteTableSB(_ rawNotes: [(attack: BeatTime, duration: BeatDuration, pitch: Pitch)]) -> NoteTable<BeatTime, Pitch> {
    var ntab = NoteTable<BeatTime, Pitch>()

    for rawNote in rawNotes {
        ntab.insert(attack: rawNote.attack,
                    duration: rawNote.duration,
                    pitch: rawNote.pitch)
    }

    return ntab
}

func makeNoteTriplesSB(_ noteTable: NoteTable<BeatTime, Pitch>) -> [NoteTripleSB] {
    noteTable.notes.map {
        NoteTripleSB(attack: $0.attack,
                     duration: $0.duration,
                     pitch: $0.startPitch)
    }
}

//
// One beat each.  Named after its second pitch, so that templates read sensibly in failures.
//
func makeOneBeatWork(_ pitches: [Pitch]) -> Work {
    var noteTable = NoteTable<BeatTime, Pitch>()

    for (index, pitch) in pitches.enumerated() {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: BeatTime(numberValue: Number(index))!,
                         duration: 1,
                         pitch: pitch)
    }

    let name = switch pitches.dropFirst().first {
    case .e4:
        "Thirds"

    case .g4:
        "Fifths"

    default:
        "Melody"
    }

    return Work(name: name,
                content: .standardBeat([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

func makeOrganPatch() throws -> Patch {
    try #require(Patch(.generalMIDI1(program: 20)))
}

func makeOrganPatchTable() throws -> PatchTable {
    let patch = try #require(Patch(.generalMIDI1(program: 20)))
    let assignment = try #require(PatchTable.Assignment(patch: patch))

    return PatchTable([Fixtures.vanilla: assignment])
}

//
// A standard beat work: a C4 with a figure before (D5, a sixteenth), a figure after (E4), a
// trill with a written partner (D4), and an arpeggio in group 1; a plain D5; and an E4 in
// group 2.
//
func makeOrnamentedStandardWork() throws -> Work {
    var table = BeatNotes()

    try table.insert(attack: 0,
                     duration: 1,
                     pitch: .c4,
                     ornamentation: .init(graceBefore: graceFigure([.d5], length: positiveBeats(1, 16)),
                                          graceAfter: graceFigure([.e4]),
                                          ornament: ornament(.trill, .step(.above, written: .d4)),
                                          arpeggio: BeatNotes.Arpeggio(group: 1)))
    table.insert(attack: 1, duration: 1, pitch: .d5)
    try table.insert(attack: 2,
                     duration: 1,
                     pitch: .e4,
                     ornamentation: .init(arpeggio: BeatNotes.Arpeggio(group: 2)))

    return Work(content: .standardBeat([Part(name: "Piano", noteTable: table)], TempoMap(), MeterTable(), KeyTable()))
}

// An A4 (440 Hz) with a figure before and a trill with a written partner.
func makeOrnamentedWallWork(graceBefore: Frequency,
                            partner: Frequency) throws -> Work {
    let event = try #require(NoteTable<WallTime, Frequency>.GraceFigure.Event(pitches: [graceBefore]))
    let figure = try #require(NoteTable<WallTime, Frequency>.GraceFigure(events: [event]))
    let trill = try #require(NoteTable<WallTime, Frequency>.Ornament(sign: .trill, partner: .step(.above, written: partner)))
    var table = NoteTable<WallTime, Frequency>()

    try table.insert(attack: wallTime(0),
                     duration: wallDuration(500),
                     pitch: Frequency(440),
                     ornamentation: .init(graceBefore: figure, ornament: trill))

    return Work(content: .absoluteWall([Part(name: "Synth", noteTable: table)], KeyTable()))
}

//
// Two parts holding the same notes, identities and all, which no work may contain.
//
func makePartsSharingNotes() -> (Part<BeatTime, Pitch>, Part<BeatTime, Pitch>) {
    var noteTable = NoteTable<BeatTime, Pitch>()

    noteTable.insert(attack: 0, duration: 1, pitch: .c4)
    noteTable.insert(attack: 1, duration: 1, pitch: .e4)

    return (Part(name: "Violin", noteTable: noteTable),
            Part(name: "Cello", noteTable: noteTable))
}

func makePlainSourcePart() -> Part<BeatTime, Pitch> {
    var noteTable = NoteTable<BeatTime, Pitch>()

    for (offset, pitch) in [Pitch.c4, .e4, .g4, .c4].enumerated() {
        noteTable.insert(attack: beatTime(Number(2 + offset)),
                         // swiftlint:disable:next force_unwrapping
                         duration: BeatDuration(numberValue: 1)!,
                         pitch: pitch)
    }

    return Part(name: "Piano",
                noteTable: noteTable)
}

func makePlainSourceWork() -> Work {
    Work(name: "Plain",
         content: .standardBeat([makePlainSourcePart()], TempoMap(), MeterTable(), KeyTable()))
}

func makePosition(beat: Int?) -> MeterTable.Position {
    MeterTable.Position(bar: 1,
                        beat: beat,
                        offset: .zero,
                        beatLength: beat.map { _ in beats(frac(1, 4)) })
}

// A renderer of these standard beat parts at ♩ = 60.
func makeRenderer(_ parts: [Part<BeatTime, Pitch>],
                  rules: InterpretationRules? = nil,
                  meterTable: MeterTable = MeterTable(),
                  keyTable: KeyTable<BeatTime> = KeyTable()) -> Renderer<BeatTime, Pitch> {
    Renderer(parts: parts,
             workRules: rules,
             clock: RenderingClock(tempoMap: TempoMap(defaultTempo: Tempo(60)),
                                   meterTable: meterTable,
                                   keyTable: keyTable))
}

//
// Down at 1, re-pedaled at 3, up at 5.
//
func makeRepedaledPedalTable() -> PedalTable<BeatTime> {
    var table = PedalTable<BeatTime>()

    table.insert(time: 1, level: .down)
    table.insert(time: 3, level: .up)
    table.insert(time: 3, level: .down)
    table.insert(time: 5, level: .up)

    return table
}

//
// C D, a four-beat rest, E F, a one-beat rest, then G held for four beats.
//
func makeRestSplitTune() -> Work {
    var noteTable = NoteTable<BeatTime, Pitch>()

    for (attack, duration, pitch) in [(0, 1, Pitch.c4), (1, 1, .d4), (6, 1, .e4), (7, 1, .f4), (9, 4, .g4)] as [(Number, Number, Pitch)] {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: BeatTime(numberValue: attack)!,
                         duration: beats(duration),
                         pitch: pitch)
    }

    return Work(name: "Tune",
                content: .standardBeat([Part(name: "Flute", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

func makeRuledWork() -> Work {
    var part = Part<BeatTime, Pitch>(name: "Violin",
                                     interpretationRules: ruledPartRules())

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
    part.markTable.insert(time: 1, mark: .caesura(nil))

    return Work(name: "Ruled",
                content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()),
                interpretationRules: ruledWorkRules())
}

//
// A melody starting at beat 2, in a part whose maps change before then — so that the setting at
// its first attack differs from the setting at time zero.
//
func makeSourceContextWork(instrumentID: InstrumentID = Fixtures.oboe) -> Work {
    var part = makePlainSourcePart()

    part.dynamicMap.insert(time: .zero, dynamic: .f)
    part.instrumentTable.insert(time: .zero, instrumentID: Fixtures.flute)
    part.instrumentTable.insert(time: beatTime(1), instrumentID: instrumentID)
    part.panMap.insert(time: .zero, pan: Pan(horizontal: 30))
    part.panMap.insert(time: beatTime(1), pan: Fixtures.leftPan)

    var tempoMap = TempoMap()

    tempoMap.insert(beatTime: .zero, tempo: Tempo(120))
    tempoMap.insert(beatTime: beatTime(1), tempo: Fixtures.slowTempo)

    return Work(name: "Tune",
                content: .standardBeat([part], tempoMap, MeterTable(), KeyTable()),
                instruments: Fixtures.instruments,
                defaultInstrumentID: Fixtures.vanilla)
}

func makeStandardBeatBody(_ parts: [Part<BeatTime, Pitch>]) throws -> Work.BeatBody<Pitch> {
    let work = Work(content: .standardBeat(parts, TempoMap(), MeterTable(), KeyTable()))

    return try #require(work.content.body as? Work.BeatBody<Pitch>)
}

//
// A note table snapshot of one note: `startPitch` gliding to `endPitch` (by default, a C4 that
// doesn't glide).
//
func makeStandardBeatNote(attack: Number,
                          duration: Number,
                          startPitch: Pitch = .c4,
                          endPitch: Pitch? = nil) throws -> NoteTable<BeatTime, Pitch>.Note {
    var table = NoteTable<BeatTime, Pitch>()

    table.insert(attack: beatTime(attack),
                 duration: beats(duration),
                 startPitch: startPitch,
                 endPitch: endPitch ?? startPitch)

    return try #require(table.first)
}

func makeStandardBeatWork(_ notes: [(Number, Number, Pitch)]) -> Work {
    var noteTable = NoteTable<BeatTime, Pitch>()

    for (attack, duration, pitch) in notes {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: BeatTime(numberValue: attack)!,
                         // swiftlint:disable:next force_unwrapping
                         duration: BeatDuration(numberValue: duration)!,
                         pitch: pitch)
    }

    return Work(content: .standardBeat([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

//
// Notes from 2 to 6, where the meter changes at 4, the key at 3, and the tempo steps at 3 and
// ramps from 4 to 8.
//
func makeTableCopyingSource() throws -> Work {
    var part = Part<BeatTime, Pitch>(name: "Piano")
    var tempoMap = TempoMap()

    part.strands[0].noteTable.insert(attack: 2, duration: 2, pitch: .c4)
    part.strands[0].noteTable.insert(attack: 4, duration: 2, pitch: .d4)

    tempoMap.insert(beatTime: 0, tempo: Tempo(96))
    tempoMap.insert(beatTime: 3, tempo: Tempo(96))
    tempoMap.insert(beatTime: 3, tempo: Tempo(72))
    tempoMap.insert(beatTime: 4, tempo: Tempo(80))
    tempoMap.insert(beatTime: 8, tempo: Tempo(160))

    return try Work(content: .standardBeat([part],
                                           tempoMap,
                                           makeMeterTable([(0, "4/4"), (4, "3/4")]),
                                           makeKeyTable([(0, 1), (3, 2)])))
}

//
// A beat-time table rule, applying to every kind of table and opting none in by default, with no
// note time ranges unless given.
//
func makeTableRule(applyTo: TransformTargets = .all,
                   alsoCarry: TransformTargets = [],
                   noteTimeRange: ClosedRange<BeatTime>? = nil,
                   strandRanges: [ClosedRange<BeatTime>?]? = nil,
                   strandSelections: [Work.StrandSelection?]) -> Part<BeatTime, Pitch>.TableRule {
    Part.TableRule(alsoCarry: alsoCarry,
                   applyTo: applyTo,
                   noteTimeRange: noteTimeRange,
                   strandRanges: strandRanges ?? strandSelections.map { _ in nil },
                   strandSelections: strandSelections)
}

func makeTempoWork(_ tempoMap: TempoMap,
                   notes: [(attack: Number, duration: Number)]) -> Work {
    var part = Part<BeatTime, Pitch>(name: "Piano")

    for note in notes {
        part.strands[0].noteTable.insert(attack: beatTime(note.attack), duration: beats(note.duration), pitch: .c4)
    }

    return Work(content: .standardBeat([part], tempoMap, MeterTable(), KeyTable()))
}

func makeTimeCodeExtras() -> Extras {
    Extras(elements: [Extra(name: Extra.midiTimeCode.name,
                            values: [.string("25"), .int(40)])])
}

//
// Two strands: a right hand with two notes, and a left hand with one and a dynamic map of its
// own, with an entry at its note.
//
// The vanilla fixtures plus transposing clarinets in B♭ and A, a trumpet in B♭ and a guitar
// sounding an octave lower.
func makeTransposingInstruments() throws -> [InstrumentID: Instrument] {
    var instruments = Fixtures.instruments

    for (name, interval) in [("ClarinetBb", "-M2"), ("ClarinetA", "-m3"), ("TrumpetBb", "-M2"), ("Guitar8vb", "-P8")] {
        let instrument = try #require(Instrument(name: name,
                                                 profile: Instrument.Profile(transposition: makeTransposition(interval))))

        instruments[instrumentID(name)] = instrument
    }

    return instruments
}

// A part whose gap plays the default clarinet in B♭, with a clarinet in A from beat 4 and a
// flute from beat 8; concert keys C major, then D major from beat 6.
func makeTransposingWork() throws -> (Work, Part<BeatTime, Pitch>) {
    var part = Part<BeatTime, Pitch>(name: "Clarinet")

    part.instrumentTable.insert(time: 4, instrumentID: instrumentID("ClarinetA"))
    part.instrumentTable.insert(time: 8, instrumentID: Fixtures.flute)

    var instruments = try makeTransposingInstruments()

    instruments[Fixtures.vanilla] = instruments[instrumentID("ClarinetBb")]

    let work = try Work(content: .standardBeat([part], TempoMap(), MeterTable(), makeKeyTable([(0, 0), (6, 2)])),
                        instruments: instruments,
                        defaultInstrumentID: Fixtures.vanilla)

    return (work, part)
}

func makeTransposingWork(_ part: Part<BeatTime, Pitch>,
                         keys: [(Number, Int)]) throws -> Work {
    try Work(content: .standardBeat([part], TempoMap(), MeterTable(), makeKeyTable(keys)),
             instruments: makeTransposingInstruments(),
             defaultInstrumentID: Fixtures.vanilla)
}

func makeTransposition(_ stringValue: String) throws -> Instrument.Transposition {
    try Instrument.Transposition(stringValue: stringValue)
}

func makeTwoHandPiano() -> Part<BeatTime, Pitch> {
    var rightHand = NoteTable<BeatTime, Pitch>()
    var leftHand = NoteTable<BeatTime, Pitch>()
    var leftDynamics = DynamicMap<BeatTime>()

    rightHand.insert(attack: 0, duration: 1, pitch: .e4)
    rightHand.insert(attack: 1, duration: 1, pitch: .g4)
    leftHand.insert(attack: 1, duration: 2, pitch: .c3)
    leftDynamics.insert(time: 1, dynamic: .p)

    return Part(name: "Piano",
                strands: [Strand(name: "RH", noteTable: rightHand),
                          Strand(name: "LH", noteTable: leftHand, dynamicMap: leftDynamics)])
}

// A wall-time key table from (milliseconds, fifths) pairs.
func makeWallKeyTable(_ entries: [(UInt, Int)]) throws -> KeyTable<WallTime> {
    var table = KeyTable<WallTime>()

    for (time, fifths) in entries {
        try table.insert(time: wallTime(time), key: key(fifths))
    }

    return table
}

// A standard wall-time work with one note a second, each a second long, and this key table.
func makeWallKeyWork(_ keyTable: KeyTable<WallTime>,
                     pitches: [Pitch] = [.c4, .g4]) -> Work {
    var part = Part<WallTime, Pitch>(name: "Piano")

    for (index, pitch) in pitches.enumerated() {
        part.strands[0].noteTable.insert(attack: wallTime(UInt(index) * 1_000), duration: wallDuration(1_000), pitch: pitch)
    }

    return Work(content: .standardWall([part], keyTable))
}

// Four quarter-second notes from time 0, as `makePlainSourcePart()` in wall time.
func makeWallSourcePart() -> Part<WallTime, Pitch> {
    var noteTable = NoteTable<WallTime, Pitch>()

    for (offset, pitch) in [Pitch.c4, .e4, .g4, .c4].enumerated() {
        noteTable.insert(attack: wallTime(UInt(offset) * 250),
                         // swiftlint:disable:next force_unwrapping
                         duration: WallDuration(uintValue: 250_000)!,
                         pitch: pitch)
    }

    return Part(name: "Piano",
                noteTable: noteTable)
}

func makeWallWork(frequencies: [Frequency]) -> Work {
    var table = NoteTable<WallTime, Frequency>()

    for (index, frequency) in frequencies.enumerated() {
        table.insert(attack: WallTime(UInt(index)), duration: 1, pitch: frequency)
    }

    return Work(content: .absoluteWall([Part(name: "Synth", noteTable: table)], KeyTable()))
}

func makeWallWork(noteNumbers: [NoteNumber]) -> Work {
    var table = NoteTable<WallTime, NoteNumber>()

    for (index, noteNumber) in noteNumbers.enumerated() {
        table.insert(attack: WallTime(UInt(index)), duration: 1, pitch: noteNumber)
    }

    return Work(content: .keyboardWall([Part(name: "Piano", noteTable: table)], KeyTable()))
}

func makeWorkInfo() -> Work.Info {
    Work.Info(title: "Aubade",
              subtitles: ["for violin"],
              alternateTitles: ["Dawn Song"],
              parentWorkTitle: "Suite No. 1",
              dedication: "To my teacher",
              credits: Credit(name: "J. Smith", role: .composer).map { [$0] } ?? [],
              rights: RightsNotice(text: "© 2026 J. Smith", scope: .music).map { [$0] } ?? [],
              remarks: Remark(text: "Written at dawn.", label: "history").map { [$0] } ?? [])
}

// Notes at 0 and 1 (a half note) and at 4; a fermata at 1 over a half, and a caesura at 2.
func markedPart() -> Part<BeatTime, Pitch> {
    var part = Part<BeatTime, Pitch>(name: "Test")

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
    part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .d4)
    part.strands[0].noteTable.insert(attack: 4, duration: 1, pitch: .e4)
    part.markTable.insert(time: 1, mark: longFermataMark(beats(frac(1, 2))))
    part.markTable.insert(time: 2, mark: .caesura(nil))

    return part
}

func markedPartRules() -> InterpretationRules {
    InterpretationRules(arpeggio: ArpeggioRules(direction: .down), caesura: positiveSeconds(1))
}

// A quarter-note fermata at 1 and a caesura at 2.
func markedTable() -> MarkTable<BeatTime> {
    var table = MarkTable<BeatTime>()

    table.insert(time: 1, mark: fermataMark(beats(frac(1, 4))))
    table.insert(time: 2, mark: .caesura(nil))

    return table
}

func meter(_ plain: String) -> Meter {
    // swiftlint:disable:next force_unwrapping
    Meter(plain: plain)!
}

//
// `HarpPedalFixture.makePart()` (notes at 0, 2 and 4, C4 to B4), with a bass muffle at 1 and
// a muffle of the D3 and A3 strings at 3.
//
func muffledHarpPart() throws -> Part<BeatTime, Pitch> {
    var part = HarpPedalFixture.makePart()

    part.harpMuffles.insert(time: 1, muffle: .bassWire)
    try part.harpMuffles.insert(time: 3, muffle: HarpMuffle(parsing: "D3 A3"))

    return part
}

//
// A harp muffle table with a bass muffle at 1/2 and an all-strings muffle at 3/2.
//
func muffleTable() -> HarpMuffleTable<BeatTime> {
    var table = HarpMuffleTable<BeatTime>()

    table.insert(time: beatTime(frac(1, 2)), muffle: .bassWire)
    table.insert(time: beatTime(frac(3, 2)), muffle: .all)

    return table
}

func notesPerSecond(_ value: Number) -> NotesPerSecond {
    // swiftlint:disable:next force_unwrapping
    NotesPerSecond(numberValue: value)!
}

//
// The pitch of this letter and accidental in octave 4.
//
func octave4Pitch(_ letter: Pitch.Letter,
                  _ accidental: Pitch.Accidental) -> Pitch {
    Pitch(pitchClass: PitchClass(letter: letter,
                                 accidental: accidental),
          octave: .init(intValue: 4)!)        // swiftlint:disable:this force_unwrapping
}

// An ornament from these parts, which must fit together.
func ornament(_ sign: BeatNotes.Ornament.Sign?,
              _ partner: BeatNotes.Ornament.Partner,
              _ execution: BeatNotes.OrnamentExecution? = nil) throws -> BeatNotes.Ornament {
    try #require(BeatNotes.Ornament(sign: sign,
                                    partner: partner,
                                    execution: execution))
}

//
// The harp pedal table `Work.pedalHarpPart(_:from:)` gives the one harp part of `harpWork`, with
// the work it's in.
//
func pedaledHarpPart(_ notes: [WrittenNote],
                     entries: [(time: Number, changes: String)] = [(0, "")],
                     fifths: Int? = nil,
                     from: Number? = nil) throws -> PedaledTable {
    var work = try harpWork(notes, entries: entries, fifths: fifths)

    try work.pedalHarpPart(work.partIDs[0], from: from.map { .beat(beatTime($0)) })

    return try PedaledTable(harpPedals: #require(work.part(work.partIDs[0], as: Part<BeatTime, Pitch>.self)).harpPedals,
                            work: work)
}

func pedalLevel(_ numerator: Int,
                _ denominator: Int) -> Pedal.Level {
    Pedal.Level(Number(numerator: numerator, denominator: denominator))
}

func pianoFrequency(of noteNumber: NoteNumber) -> Frequency {
    KeyboardToAbsolutePitchConverter().convert(noteNumber).require()
}

// A renderer's notes as plain numbers, ordered by start, then pitch.
func plainNotes(_ notes: [Renderer<BeatTime, Pitch>.Note]) -> [RenderedNote] {
    notes.map { RenderedNote($0.start, $0.end - $0.start, $0.startPitch, $0.endPitch) }
        .sorted { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
}

// A positive beat duration of `numerator / denominator` whole notes.
func positiveBeats(_ numerator: Int,
                   _ denominator: Int = 1) -> PositiveDuration<BeatDuration> {
    // swiftlint:disable:next force_unwrapping
    PositiveDuration(beats(frac(numerator, denominator)))!
}

// A positive wall duration of `numerator / denominator` seconds.
func positiveSeconds(_ numerator: Int,
                     _ denominator: Int = 1) -> PositiveDuration<WallDuration> {
    // swiftlint:disable:next force_unwrapping
    PositiveDuration(WallDuration(numberValue: frac(numerator, denominator))!)!
}

// A proportion of `numerator / denominator`, which must be valid.
func proportion(_ numerator: Int,
                _ denominator: Int) -> Proportion {
    // swiftlint:disable:next force_unwrapping
    Proportion(numberValue: frac(numerator, denominator))!
}

func quarterFermataMark(_ quarters: Int) -> Mark<BeatTime> {
    .fermata(Fermata(), span: positiveBeats(quarters, 4))
}

// The rendered notes of a one-part standard beat work of these notes.
func render(_ notes: [WrittenNote],
            rules: InterpretationRules? = nil,
            meterTable: MeterTable = MeterTable(),
            keyTable: KeyTable<BeatTime> = KeyTable()) throws -> [RenderedNote] {
    let work = try renderingWork([renderingPart(notes)],
                                 meterTable: meterTable,
                                 keyTable: keyTable,
                                 rules: rules)

    return try #require(renderedNotes(work.rendered()).first)
}

// The rendered notes of each part of a standard beat rendering, ordered by start, then pitch.
func renderedNotes(_ rendering: Work.Rendering) throws -> [[RenderedNote]] {
    guard case let .standardBeat(parts, _, _, _) = rendering.work.content.cases
    else { throw Work.Error.unsupportedStandardConversion }

    return parts.map { part in
        part.strands[0].noteTable.map { RenderedNote($0.attack.numberValue, $0.duration.numberValue, $0.startPitch, $0.endPitch) }
            .sorted { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
    }
}

//
// The first part's rendered notes, ordered by start, then pitch, each with whether it carries
// `Extra.ornamentNote`.
//
func renderedOrnamentFlags(_ notes: [WrittenNote]) throws -> [(pitch: Pitch, isOrnamentNote: Bool)] {
    let work = try renderingWork([renderingPart(notes)])

    guard case let .standardBeat(parts, _, _, _) = try work.rendered().work.content.cases
    else { throw Work.Error.unsupportedStandardConversion }

    return try #require(parts.first).strands[0].noteTable
        .sorted { ($0.attack, $0.startPitch) < ($1.attack, $1.startPitch) }
        .map { ($0.startPitch, $0.extras?.contains(.ornamentNote) ?? false) }
}

// A rendered work's notes, by part, then by strand, each strand in time order.
func renderedStrandNotes(_ rendering: Work.Rendering) throws -> [[[RenderedNote]]] {
    guard case let .standardBeat(parts, _, _, _) = rendering.work.content.cases
    else { throw Work.Error.unsupportedStandardConversion }

    return parts.map { part in
        part.strands.map { strand in
            strand.noteTable.map { RenderedNote($0.attack.numberValue, $0.duration.numberValue, $0.startPitch, $0.endPitch) }
                .sorted { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
        }
    }
}

// The start pitches of a one-part standard wall work of these notes and keys, once rendered, in
// attack order; empty if the rendering isn't standard wall time.
func renderedWallPitches(_ noteTable: NoteTable<WallTime, Pitch>,
                         keyTable: KeyTable<WallTime>) throws -> [Pitch] {
    let work = Work(content: .standardWall([Part(name: "W", noteTable: noteTable)], keyTable))

    guard case let .standardWall(parts, _) = try work.rendered().work.content.cases,
          let notes = parts.first?.strands[0].noteTable
    else { return [] }

    return notes.sorted { $0.attack < $1.attack }.map(\.startPitch)
}

// When a beat time sounds in a rendered work, in seconds, rounded to the millisecond.
func renderedWallSeconds(_ rendering: Work.Rendering,
                         at time: Number) throws -> Number {
    let tempoMap = try #require(rendering.work.tempoMap)
    let seconds = TimeConverter(tempoMap: tempoMap).wallTime(at: beatTime(time)).numberValue

    return round(seconds * 1_000) / 1_000
}

// A standard beat part of these notes, with these rules.
func renderingPart(_ notes: [WrittenNote],
                   rules: InterpretationRules? = nil) throws -> Part<BeatTime, Pitch> {
    var table = BeatNotes()

    for note in notes {
        try table.insert(attack: beatTime(note.attack),
                         duration: beats(note.duration),
                         startPitch: note.pitch,
                         endPitch: note.endPitch ?? note.pitch,
                         extras: note.extras,
                         ornamentation: note.ornamentation)
    }

    return Part(name: "Part", noteTable: table, interpretationRules: rules)
}

// A standard beat work at ♩ = 60 of these parts.
// A part with one strand of written notes per element of `strands`, in order.
func renderingStrandedPart(_ strands: [[WrittenNote]]) throws -> Part<BeatTime, Pitch> {
    try Part(name: "Stranded",
             strands: strands.map { try Strand(noteTable: renderingPart($0).strands[0].noteTable) })
}

func renderingWork(_ parts: [Part<BeatTime, Pitch>],
                   meterTable: MeterTable = MeterTable(),
                   keyTable: KeyTable<BeatTime> = KeyTable(),
                   rules: InterpretationRules? = nil) -> Work {
    Work(content: .standardBeat(parts, TempoMap(defaultTempo: Tempo(60)), meterTable, keyTable),
         interpretationRules: rules)
}

//
// Replaces the text of the file at `path` in a saved project's unzipped `root`.
//
func rewriteFile(_ root: FileWrapper,
                 _ path: [String],
                 _ transform: (String) -> String) throws {
    let directory = try #require(root.fileWrappers?[path[0]])
    let file = try #require(directory.fileWrappers?[path[1]])
    let data = try #require(file.regularFileContents)
    let text = try #require(String(bytes: data, encoding: .utf8))
    let newText = transform(text)

    #expect(newText != text)

    directory.removeFileWrapper(file)
    directory.addRegularFile(withContents: Data(newText.utf8),
                             preferredFilename: path[1])
}

//
// Each pitch's notes' releases, in attack order, in the first part of `work` rendered with harp
// strings ringing, from a harp part of these notes and entries at ♩ = 60.
//
func ringingReleases(_ notes: [WrittenNote],
                     entries: [(time: Number, changes: String)] = [(0, "")]) throws -> [Pitch: [Number]] {
    try ringingReleases(harpPart(notes, entries: entries))
}

//
// Each pitch's notes' releases, in attack order, of `part` alone in a standard beat work at this
// tempo, rendered with harp strings ringing.
//
func ringingReleases(_ part: Part<BeatTime, Pitch>,
                     tempo: UInt = 60) throws -> [Pitch: [Number]] {
    let work = Work(content: .standardBeat([part], TempoMap(defaultTempo: Tempo(tempo)), MeterTable(), KeyTable()))

    return try ringingReleases(of: work.rendered(options: RenderingOptions(letsHarpStringsRing: true)).work)
}

//
// Each pitch's notes' releases, in attack order, in the first part of `work`.
//
func ringingReleases(of work: Work) throws -> [Pitch: [Number]] {
    let part = try #require(work.part(work.partIDs[0], as: Part<BeatTime, Pitch>.self))
    var releases: [Pitch: [Number]] = [:]

    for note in part.strands.flatMap({ Array($0.noteTable) }).sorted(by: { $0.attack < $1.attack }) {
        releases[note.startPitch, default: []].append(note.release.number)
    }

    return releases
}

//
// A harp part that rings an F2 wire string from 0 and changes F to sharp at 1 (4 s later at
// ♩ = 60), a warning unless a muffle clears it; with these muffles (time, text form) and notes
// besides the F2.
//
func ringingWirePart(muffles: [(time: Number, text: String)],
                     notes: [WrittenNote] = []) throws -> Part<BeatTime, Pitch> {
    var part = try harpPart([WrittenNote(0, frac(1, 4), .f2)] + notes,
                            entries: [(0, ""), (1, "F♯")])

    for muffle in muffles {
        try part.harpMuffles.insert(time: beatTime(muffle.time), muffle: HarpMuffle(parsing: muffle.text))
    }

    return part
}

func rollArpeggio(_ anchor: ArpeggioAnchor) -> BeatNotes.Arpeggio {
    BeatNotes.Arpeggio(group: 1,
                       execution: BeatNotes.ArpeggioExecution(spread: .perTone(positiveBeats(1, 32)),
                                                              anchor: anchor))
}

//
// A part of two strands, each with one note of the same roll, group 1.
//
func rolledAcrossStrandsPart() throws -> Part<BeatTime, Pitch> {
    let upper = try renderingPart([WrittenNote(0, 1, .c5, rollOrnamentation(group: 1))])
    let lower = try renderingPart([WrittenNote(0, 1, .c3, rollOrnamentation(group: 1))])

    return Part(name: "Keys", strands: [upper.strands[0], lower.strands[0]])
}

func rolledAcrossStrandsPart(in work: Work,
                             at index: Int = 0) throws -> Part<BeatTime, Pitch> {
    try #require(work.part(work.partIDs[index], as: Part<BeatTime, Pitch>.self))
}

// A rolled chord tone, a thirty-second apart.
func rollOrnamentation(group: ArpeggioGroup = 1,
                       direction: ArpeggioDirection? = nil,
                       anchor: ArpeggioAnchor? = nil) -> BeatNotes.Ornamentation {
    BeatNotes.Ornamentation(arpeggio: BeatNotes.Arpeggio(group: group,
                                                         direction: direction,
                                                         execution: BeatNotes.ArpeggioExecution(spread: .perTone(positiveBeats(1, 32)),
                                                                                                anchor: anchor)))
}

func ruledPartRules() -> InterpretationRules {
    InterpretationRules(caesura: positiveSeconds(3))
}

func ruledWorkRules() -> InterpretationRules {
    InterpretationRules(arpeggio: ArpeggioRules(direction: .down), caesura: positiveSeconds(2))
}

func sampleExtras(_ value: String) -> Extras {
    Extras(elements: [Extra(name: "sample", values: [.string(value)])])
}

// An ornamentation of one slashed grace note of this pitch.
func slashedGrace(_ pitch: Pitch) throws -> BeatNotes.Ornamentation {
    try BeatNotes.Ornamentation(graceBefore: graceFigure([pitch], isSlashed: true))
}

func slurExtras(start: SlurHalf? = nil,
                end: SlurHalf? = nil) -> Extras {
    var elements: [Extra] = []

    if let start {
        elements.append(Extra(name: Extra.slurStart.name, values: start.values))
    }

    if let end {
        elements.append(Extra(name: Extra.slurEnd.name, values: end.values))
    }

    return Extras(elements: elements)
}

//
// The slur IDs on the halves of `strand`'s slurs.
//
func slurIDs(in strand: Strand<BeatTime, Pitch>) -> Set<String> {
    strand.noteTable.slurIDs
}

// The slur markers on each note of `strand`, in time order.
func slurMarkers(in strand: Strand<BeatTime, Pitch>) -> [[Extra.Name]] {
    let names = [Extra.slurStart.name, Extra.slurEnd.name]

    return strand.noteTable.map { note in
        (note.extras?.elements ?? []).map(\.name).filter(names.contains)
    }
}

// The slur markers on each note of `table`, by note.
func slurMarkersByNote(_ table: NoteTable<BeatTime, Pitch>) -> [NoteID: [String]] {
    let names = [Extra.slurStart.name, Extra.slurEnd.name]

    return Dictionary(uniqueKeysWithValues: table.notes.map { note in
        (note.noteID, (note.extras?.elements ?? []).map(\.name).filter(names.contains).map(\.stringValue))
    })
}

//
// The slur IDs on `note`'s slur halves, in the order its extras hold them (by name).
//
func slurValues(_ note: NoteTable<BeatTime, Pitch>.StoredNote) -> [String] {
    (note.extras?.elements ?? []).compactMap { element in
        guard element.name == Extra.slurStart.name || element.name == Extra.slurEnd.name,
              case let .string(slurID)? = element.values.first
        else { return nil }

        return slurID
    }
}

// A violin whose "Melody" strand slurs C4 at 0, D4 at 1 and E4 at 2 (slur 1), and whose
// "Copies" strand is empty.
func slurredViolinWork() -> Work {
    var melody = NoteTable<BeatTime, Pitch>()

    melody.insert(attack: 0,
                  duration: 1,
                  pitch: .c4,
                  extras: Extras(elements: [Extra(name: Extra.slurStart.name, values: [.string("1")])]))
    melody.insert(attack: 1,
                  duration: 1,
                  pitch: .d4)
    melody.insert(attack: 2,
                  duration: 1,
                  pitch: .e4,
                  extras: Extras(elements: [Extra(name: Extra.slurEnd.name, values: [.string("1")])]))

    let violin = Part(name: "Violin",
                      strands: [Strand(name: "Melody", noteTable: melody),
                                Strand(name: "Copies", noteTable: NoteTable())])

    return Work(content: .standardBeat([violin],
                                       TempoMap(),
                                       MeterTable(),
                                       KeyTable()),
                instruments: Fixtures.instruments,
                defaultInstrumentID: Fixtures.vanilla)
}

func sortedJointStates(of template: Template) throws -> [Template.State<BeatTime, Pitch>] {
    guard case let .standardBeat(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try #require(model.chains.chain(for: .joint)).states.sorted()
}

func sortedStandardBeatStates(of template: Template,
                              _ role: Template.ChainRole) throws -> [Template.State<BeatTime, Pitch>] {
    guard case let .standardBeat(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try #require(model.chains.chain(for: role)).states.sorted()
}

func standardBeatChain(of template: Template,
                       _ role: Template.ChainRole) throws -> MarkovChain<Template.State<BeatTime, Pitch>> {
    switch template.content {
    case let .standardBeat(model):
        return try #require(model.chains.chain(for: role))

    default:
        throw Template.Error.incompatibleOptions
    }
}

func standardBeatNoteEvents(of work: Work) throws -> [NoteEvent<BeatTime, Pitch>] {
    try standardBeatNoteTable(of: work).extractNoteEvents()
}

func standardBeatNoteEventsOrEmpty(of work: Work) -> [NoteEvent<BeatTime, Pitch>] {
    guard case let .standardBeat(parts, _, _, _) = work.content.cases
    else { return [] }

    return parts.first?.strands[0].noteTable.extractNoteEvents() ?? []
}

func standardBeatNoteTable(of work: Work) throws -> NoteTable<BeatTime, Pitch> {
    guard case let .standardBeat(parts, _, _, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try #require(parts.first).strands[0].noteTable
}

func standardBeatNoteTriples(of work: Work) throws -> [NoteTripleSB] {
    guard case let .standardBeat(parts, _, _, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteTriplesSB(#require(parts.first).strands[0].noteTable)
}

func standardBeatParts(of work: Work) -> [Part<BeatTime, Pitch>] {
    guard case let .standardBeat(parts, _, _, _) = work.content.cases
    else { return [] }

    return parts
}

func standardBeatPitches(of work: Work) throws -> [Pitch] {
    guard case let .standardBeat(parts, _, _, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteTriplesSB(#require(parts.first).strands[0].noteTable).map(\.pitch)
}

func standardBeatStates(of template: Template,
                        _ role: Template.ChainRole) throws -> [Template.State<BeatTime, Pitch>] {
    try standardBeatChain(of: template, role).states
}

//
// Each transition of the chain with `role`, by its source and target, with its weight.
//
func standardBeatTransitions(of template: Template,
                             _ role: Template.ChainRole) throws -> [String: UInt] {
    guard case let .standardBeat(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    var result: [String: UInt] = [:]

    try #require(model.chains.chain(for: role)).forEach { transition in
        result["\(transition.source) → \(transition.target)"] = transition.weight
    }

    return result
}

func standardBeatVocabulary(of template: Template) throws -> Template.Vocabulary<BeatTime, Pitch> {
    guard case let .standardBeat(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return model.vocabulary
}

//
// Every note's attack and spelled pitch after conversion to standard pitch, across all
// strands.
//
func standardSpellings(of work: Work) throws -> Set<String> {
    let converted = try #require(try work.convert(timeBasis: .beat, pitchNotation: .standard))

    guard case let .standardBeat(parts, _, _, _) = converted.content.cases
    else { throw Work.Error.unsupportedStandardConversion }

    return Set(parts.flatMap { part in
        part.mergedNoteTable.map { "\($0.attack.numberValue)/\($0.startPitch)" }
    })
}

func standardWallDurations(of work: Work) throws -> [WallDuration] {
    guard case let .standardWall(parts, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try #require(parts.first).strands[0].noteTable.extractNoteEvents().map(\.duration)
}

func standardWallNoteEvents(of template: Template) throws -> [NoteEvent<WallTime, Pitch>] {
    guard case let .standardWall(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteEvents(#require(model.chains.chain(for: .joint)).states).sorted { $0.duration < $1.duration }
}

func standardWallPitches(of work: Work?) throws -> [Pitch] {
    guard case let .standardWall(parts, _) = try #require(work).content.cases
    else { Issue.record("Expected standard-wall content"); return [] }

    return try #require(parts.first).strands[0].noteTable.map(\.startPitch)
}

func summary(of table: MeterTable) -> [String] {
    table.map { "\($0.meter.plain)@\($0.beatTime.numberValue.simplified)" }
}

// Swaps C4 and G4 and keeps every other pitch, so a mapping can reorder a
// sorted pitch list.
func swapCAndG(_ pitch: Pitch) -> Pitch {
    switch pitch {
    case "C4":
        "G4"

    case "G4":
        "C4"

    default:
        pitch
    }
}

// A beat-to-beat note converter that swaps C4 and G4 and doubles every length.
func swappingNoteConverter() -> BeatNotes.Converter<BeatTime, Pitch> {
    BeatNotes.Converter(pitch: swapCAndG) { beats($0.numberValue * 2) }
}

//
// The traced notes of `part`, rendered alone in a standard beat work at ♩ = 60.
//
func tracedNotes(_ part: Part<BeatTime, Pitch>) throws -> [Work.TracedNote<BeatTime, Pitch>] {
    try #require(renderingWork([part]).tracedRendering().tracedNotes(partID: part.partID, as: Part<BeatTime, Pitch>.self))
}

// A figure before (D5, a sixteenth), a figure after (E4, taking a quarter of the note), a
// trill with a written partner (D4), and a fermata adding a quarter.
func transformableOrnamentation() throws -> BeatNotes.Ornamentation {
    try BeatNotes.Ornamentation(graceBefore: graceFigure([.d5], length: positiveBeats(1, 16)),
                                graceAfter: graceFigure([.e4], execution: BeatNotes.GraceExecution(fromMain: .share(proportion(1, 4)))),
                                ornament: ornament(.trill, .step(.above, written: .d4)),
                                fermata: Fermata(execution: FermataExecution(hold: .added(positiveBeats(1, 4)))))
}

func trillOrnamentation(written: Pitch?) throws -> BeatNotes.Ornamentation {
    try BeatNotes.Ornamentation(ornament: ornament(.trill, .step(.above, written: written)))
}

// A C4 half note at 0, with this fermata, and a D4 half note after it.
func twoNotePart(_ fermata: Fermata<BeatTime>? = nil) throws -> Part<BeatTime, Pitch> {
    try renderingPart([WrittenNote(0, frac(1, 2), .c4, fermata.map { BeatNotes.Ornamentation(fermata: $0) }),
                       WrittenNote(frac(1, 2), frac(1, 2), .d4)])
}

// The violin's two strands: "Melody", then "Copies".
func violinStrandIDs(_ work: Work) -> (StrandID, StrandID) {
    let strands = violinStrands(work)

    return (strands[0].strandID, strands[1].strandID)
}

func violinStrands(_ work: Work) -> [Strand<BeatTime, Pitch>] {
    // swiftlint:disable:next force_unwrapping
    work.part(work.partIDs[0], as: Part<BeatTime, Pitch>.self)!.strands
}

func wallAttacks(of work: Work) throws -> [Double] {
    guard case let .standardBeat(parts, tempoMap, _, _) = work.content.cases
    else { throw Work.Error.timeBasisMismatch(expected: .beat) }

    let converter = TimeConverter(tempoMap: tempoMap)

    return try #require(parts.first).strands[0].noteTable.map { converter.wallTime(at: $0.attack).doubleValue }
}

//
// `WallDuration(uintValue:)` and `WallTime(uintValue:)` never return `nil`.
//
func wallDuration(_ milliseconds: UInt) -> WallDuration {
    WallDuration(uintValue: milliseconds * 1_000)! // swiftlint:disable:this force_unwrapping
}

//
// A rendered beat work's clock: its times in seconds, from its tempo map, as the harp pedal
// checks hear it.
//
func wallSeconds(_ rendered: Work) -> (BeatTime) -> Number {
    let converter = TimeConverter(tempoMap: rendered.tempoMap ?? TempoMap())

    return { converter.wallTime(at: $0).numberValue }
}

func wallTime(_ milliseconds: UInt) -> WallTime {
    WallTime(uintValue: milliseconds * 1_000)! // swiftlint:disable:this force_unwrapping
}

func workJSONObject(_ work: Work) throws -> [String: Any] {
    try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(work)) as? [String: Any])
}
