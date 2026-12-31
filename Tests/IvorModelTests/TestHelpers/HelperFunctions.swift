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

func allNoteIDs(of part: Part<ScoreTime, Pitch>) -> Set<NoteID> {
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

func assembleNoteTable(_ noteEvents: [NoteEvent<ScoreTime, Pitch>]) -> NoteTable<ScoreTime, Pitch> {
    var assembler = NoteTable<ScoreTime, Pitch>.Assembler(noteEvents: noteEvents)

    return assembler.assembleNoteTable()
}

func scoreOffset(_ value: Number,
                 _ direction: TimeDirection) -> DirectedDuration<ScoreDuration> {
    DirectedDuration(duration: scoreDuration(value),
                     direction: direction)
}

func scorePart(_ work: Work,
               _ partID: PartID) throws -> Part<ScoreTime, Pitch> {
    try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self))
}

// A rendering clock for a score-time work at ♩ = 60.
func scoreRenderingClock(meterTable: MeterTable = MeterTable(),
                         keyTable: KeyTable<ScoreTime> = KeyTable()) -> RenderingClock {
    RenderingClock(tempoMap: TempoMap(defaultTempo: Tempo(60)),
                   meterTable: meterTable,
                   keyTable: keyTable)
}

func scoreDuration(_ value: Number) -> ScoreDuration {
    // swiftlint:disable:next force_unwrapping
    ScoreDuration(numberValue: value)!
}

func scoreTime(_ value: Number) -> ScoreTime {
    // swiftlint:disable:next force_unwrapping
    ScoreTime(numberValue: value)!
}

func beginCount(of template: Template,
                _ role: Template.ChainRole) throws -> UInt {
    try #require(template.accept(BeginCountVisitor(role: role)))
}

func derivations(of template: Template) throws -> [Template.Model<ScoreTime, Pitch>.Derivation] {
    try standardScoreModel(of: template).derivations
}

func blendOptions(with other: Template,
                  weight: Double = 0.4,
                  stopsAtEnd: Bool = false) -> Template.AnyGenerationOptions {
    .standardScore(StandardScoreOptions(length: .noteCount(30),
                                        stopsAtEnd: stopsAtEnd,
                                        templateMix: .blend([.init(template: .init(other), weight: weight)])))
}

//
// A part of one chord of quarter notes at 0, under bracket 1.
//
func bracketedPart(_ pitches: [Pitch]) throws -> Part<ScoreTime, Pitch> {
    try renderingPart(pitches.map { WrittenNote(0, frac(1, 4), $0, extras: Extras().settingNonArpeggioGroup(1)) })
}

// A work of C4 and E4 together, put under a bracket.
func bracketedWork() throws -> Work {
    var work = try renderingWork([renderingPart(chordNotes([.c4, .e4]))])

    try work.bracketChords(allNoteIDs(work))

    return work
}

//
// The bracket each note of a work's first part is under, by strand.
//
func bracketGroups(in work: Work) throws -> [[UInt?]] {
    try firstScorePart(of: work).strands.map { $0.noteTable.map { $0.extras?.nonArpeggioGroup?.uintValue } }
}

//
// The start pitches of the notes in `table` that carry a breath mark, lowest first.
//
func breathMarkPitches(_ table: NoteTable<ScoreTime, Pitch>) -> [Pitch] {
    table.filter { $0.extras?.contains(.breathMark) ?? false }.map(\.startPitch).sorted()
}

// A C4 at 0, lasting a beat, with `ornamentation`.
func c4Table(_ ornamentation: ScoreNotes.Ornamentation) throws -> ScoreNotes {
    var table = ScoreNotes()

    try table.insert(attack: 0, duration: 1, pitch: .c4, ornamentation: ornamentation)

    return table
}

func caseName(_ cases: Work.Content.Cases) -> String {
    switch cases {
    case .absoluteScore:
        "absoluteScore"

    case .absoluteWall:
        "absoluteWall"

    case .keyboardScore:
        "keyboardScore"

    case .keyboardWall:
        "keyboardWall"

    case .standardScore:
        "standardScore"

    case .standardWall:
        "standardWall"
    }
}

// Notes of these pitches, all at 0.
func chordNotes(_ pitches: [Pitch],
                duration: Number = frac(1, 4)) -> [WrittenNote] {
    pitches.map { WrittenNote(0, duration, $0) }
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

// A score-to-score fermata converter that doubles every length.
func doublingFermataConverter() -> FermataConverter<ScoreTime, ScoreTime> {
    FermataConverter { scoreDuration($0.numberValue * 2) }
}

func dynamicTime(of entryID: EntryID,
                 in part: Part<ScoreTime, Pitch>) -> ScoreTime? {
    part.dynamicMap.first { $0.entryID == entryID }?.time
}

func earlier(_ value: Number) -> DirectedDuration<ScoreDuration> {
    DirectedDuration(duration: scoreDuration(value), direction: .backward)
}

func emptyWork() -> Work {
    Work(content: .empty(timeBasis: .score, pitchNotation: .standard))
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

    try standardScoreChain(of: template, role).forEach { transition in
        //
        // Order-1 contexts only, so that each sequence's end counts once.
        //
        if case .end = transition.target, case let .states(states) = transition.source, states.count == 1 {
            count += transition.weight
        }
    }

    return count
}

func endTime(of noteEvents: some Sequence<NoteEvent<ScoreTime, Pitch>>) -> ScoreTime {
    noteEvents.reduce(ScoreTime.zero) { time, noteEvent in
        time.moved(by: DirectedDuration(duration: noteEvent.duration,
                                        direction: .forward)) ?? time
    }
}

//
// Every score time at or after `shift` (which the original grid covers) keeps its beat and
// offset when moved by `shift`. Bar numbers may change, as the pickup does.
//
func expectBeatsKept(from original: MeterTable,
                     to moved: MeterTable,
                     by shift: ScoreDuration,
                     earlier: Bool = false,
                     sourceLocation: SourceLocation = #_sourceLocation) {
    for tick in 0..<480 {
        let time = scoreTime(frac(tick, 96))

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
// Every score time at or after `anchor` keeps its bar and beat once stretched, and its offset
// scales with it.
//
func expectPositionsKept(from original: MeterTable,
                         to scaled: MeterTable,
                         factor: Number,
                         anchor: ScoreTime,
                         sourceLocation: SourceLocation = #_sourceLocation) {
    for tick in 0..<480 {
        let time = scoreTime(frac(tick, 96))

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
                        from start: ScoreTime,
                        to end: ScoreTime,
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
func fastTrill() throws -> ScoreNotes.Ornament {
    try ornament(.trill,
                 .step(.above, written: nil),
                 ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 12))))
}

func fermataMark(_ span: ScoreDuration) -> Mark<ScoreTime> {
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

func firstScorePart(of work: Work) throws -> Part<ScoreTime, Pitch> {
    try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))
}

func firstID(of table: MeterTable) throws -> EntryID {
    try #require(table.first).entryID
}

//
// The ID of `part`'s first note of this pitch, in any strand, or `nil` if it has none.
//
func firstNoteID(of pitch: Pitch,
                 in part: Part<ScoreTime, Pitch>) -> NoteID? {
    part.strands.lazy.compactMap { $0.noteTable.first { $0.startPitch == pitch }?.noteID }.first
}

func firstNoteSB(_ pitch: Pitch,
                 in part: Part<ScoreTime, Pitch>) -> NoteTable<ScoreTime, Pitch>.Note? {
    part.strands[0].noteTable.first { $0.startPitch == pitch }
}

func firstStrandNotes(of work: Work) throws -> [ScoreNotes.Element] {
    try Array(firstScorePart(of: work).strands[0].noteTable)
}

func firstStrandPitches(of work: Work) throws -> [Pitch] {
    try firstStrandNotes(of: work).map(\.startPitch)
}

// A meter table of 4/4 from time 0.
func fourFourMeterTable() throws -> MeterTable {
    var meterTable = MeterTable()

    try meterTable.insert(scoreTime: scoreTime(0), meter: #require(Meter(plain: "4/4")))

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
                                                spread: .perTone(positiveSeconds(1, 20)),
                                                harpChords: .flat),
                        fermata: FermataRules(holds: [.short: .stretch(fermataStretch(frac(3, 2)))],
                                              pauseAfter: positiveSeconds(1, 2)),
                        caesura: positiveSeconds(2))
}

// Every slot filled, with a written duration in each but the figure after.
func fullOrnamentation() throws -> ScoreNotes.Ornamentation {
    try ScoreNotes.Ornamentation(graceBefore: graceFigure(["D5"], length: positiveDur(1, 16)),
                                 graceAfter: graceFigure(["B4", "C5"], execution: ScoreNotes.GraceExecution(fromMain: .share(proportion(1, 4)))),
                                 ornament: ornament(.trill,
                                                    .step(.above, written: nil),
                                                    ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 32)))),
                                 arpeggio: ScoreNotes.Arpeggio(group: 1,
                                                               execution: ScoreNotes.ArpeggioExecution(spread: .perTone(positiveDur(1, 64)))),
                                 fermata: Fermata(shape: .long,
                                                  execution: FermataExecution(hold: .added(positiveDur(1, 4)))))
}

//
// The notes that twelve steps from `template` give at order 2 with a fixed seed, as text.
//
func generatedNotes(from template: Template) throws -> String {
    let options = StandardScoreOptions(order: 2, length: .noteCount(12), stopsAtEnd: false, backsOff: true)
    let work = try template.generateWork(name: "New", partName: "New", options: options, seed: 42)
    let part = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))

    return part.strands[0].noteTable
        .map { "\($0.startPitch) \($0.attack)–\($0.release)" }
        .joined(separator: ", ")
}

// A grace event of these pitches, which must be valid.
func graceEvent(_ pitches: [Pitch],
                length: PositiveDuration<ScoreDuration>? = nil,
                execution: ScoreNotes.GraceExecution? = nil) throws -> ScoreNotes.GraceFigure.Event {
    try #require(ScoreNotes.GraceFigure.Event(pitches: pitches,
                                              length: length,
                                              execution: execution))
}

// A grace figure of one event per pitch, each with this length.
func graceFigure(_ pitches: [Pitch],
                 length: PositiveDuration<ScoreDuration>? = nil,
                 isSlashed: Bool = false,
                 isTiedToMainNote: Bool = false,
                 execution: ScoreNotes.GraceExecution? = nil) throws -> ScoreNotes.GraceFigure {
    try #require(ScoreNotes.GraceFigure(events: pitches.map { try graceEvent([$0], length: length) },
                                        isSlashed: isSlashed,
                                        isTiedToMainNote: isTiedToMainNote,
                                        execution: execution))
}

// A slashed D5 before the beat, which takes a sixty-fourth from the note before.
func graceBeforeTheBeat() throws -> ScoreNotes.GraceFigure {
    try graceFigure([.d5], isSlashed: true, execution: ScoreNotes.GraceExecution(placement: .beforeBeat))
}

// A quarter note marked as a harmonic.
func harmonicNote(_ attack: Number,
                  _ pitch: Pitch) -> WrittenNote {
    WrittenNote(attack, frac(1, 4), pitch, extras: Extras(elements: [.harmonic]))
}

//
// Each pitch's notes' releases (see `ringingReleases(of:)`) once a harp's strings ring and its
// harmonics sound.
//
func harmonicRingingReleases(_ notes: [WrittenNote]) throws -> [Pitch: [Number]] {
    try ringingReleases(of: harpWork(notes).rendered(options: RenderingOptions(letsHarpStringsRing: true,
                                                                               soundsHarpHarmonics: true)).work)
}

//
// A work of one part with two strands of the same C major chord at 0: the first played on a harp,
// the second on a violin.
//
func harpAndViolinWork() throws -> Work {
    let chord = chordNotes([.c4, .e4, .g4])
    var part = try renderingStrandedPart([chord, chord])
    let harpID = InstrumentID()
    let violinID = InstrumentID()
    var violinTable = InstrumentTable<ScoreTime>()

    violinTable.insert(time: 0, instrumentID: violinID)
    part.instrumentTable.insert(time: 0, instrumentID: harpID)
    part.strands[1].instrumentTable = violinTable

    return Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                instruments: [harpID: InstrumentCatalog.Entry.harp.instrument(),
                              violinID: InstrumentCatalog.Entry.violin.instrument()],
                defaultInstrumentID: harpID)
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
                 in part: Part<ScoreTime, Pitch>) throws -> EntryID {
    try #require(part.harpPedals.first { $0.time == scoreTime(time) }?.entryID)
}

//
// The kinds of the harp pedal issues of the first part of `work`.
//
func harpIssueKinds(_ work: Work) throws -> Set<Work.HarpPedalIssue.Kind> {
    try Set(work.harpPedalIssues(partID: work.partIDs[0]).map(\.kind))
}

//
// The harp pedal issues of `part`, alone in a standard score-time work at this tempo (♩ = 60 by
// default, so a quarter note lasts a second).
//
func harpIssues(_ part: Part<ScoreTime, Pitch>,
                tempo: UInt = 60,
                rules: HarpPedalRules = HarpPedalRules(),
                interpretationRules: InterpretationRules? = nil) throws -> [Work.HarpPedalIssue] {
    let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(tempo)), MeterTable(), KeyTable()),
                    interpretationRules: interpretationRules)

    return try work.harpPedalIssues(partID: part.partID, rules: rules)
}

//
// The ID of `part`'s first note of this pitch, in any strand.
//
func harpNoteID(_ pitch: Pitch,
                in part: Part<ScoreTime, Pitch>) throws -> NoteID {
    let noteIDs = part.strands.compactMap { $0.noteTable.first { $0.startPitch == pitch }?.noteID }

    return try #require(noteIDs.first)
}

//
// A standard score harp part of these notes with these harp pedal entries: each entry's
// changes (in harp notation, such as "F♯ B♭"), applied to the setting before it, starting from
// all natural. An empty string keeps the setting before (all natural for the first entry).
//
func harpPart(_ notes: [WrittenNote],
              entries: [(time: Number, changes: String)]) throws -> Part<ScoreTime, Pitch> {
    var part = try renderingPart(notes)
    var pedals = HarpPedals.allNatural

    for entry in entries {
        if !entry.changes.isEmpty {
            pedals = try pedals.applying(HarpPedals.Changes(parsing: entry.changes))
        }

        part.harpPedals.insert(time: scoreTime(entry.time), pedals: pedals)
    }

    return part
}

// The strings named in `text`, separated by spaces.
func harpStrings(_ text: String) throws -> Set<HarpString> {
    try Set(text.split(separator: " ").map { try #require(HarpString(plain: String($0))) })
}

//
// A standard score-time work at ♩ = 60 of one harp part of these notes and harp pedal entries (see
// `harpPart`), in the key of so many fifths if given.
//
func harpWork(_ notes: [WrittenNote],
              entries: [(time: Number, changes: String)] = [(0, "")],
              fifths: Int? = nil) throws -> Work {
    let part = try harpPart(notes, entries: entries)
    let keyTable = try fifths.map { try makeKeyTable([(0, $0)]) } ?? KeyTable()

    return Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), keyTable))
}

func hasJointState(in template: Template,
                   where predicate: (StandardScoreState) -> Bool) throws -> Bool {
    var found = false

    try standardScoreChain(of: template, .joint).forEach { transition in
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
        let part = try scorePart(work, partID)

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

func jointNoteEvents(of template: Template) throws -> [NoteEvent<ScoreTime, Pitch>] {
    guard case let .standardScore(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteEvents(#require(model.chains.chain(for: .joint)).states)
}

func key(_ fifths: Int,
         _ mode: Key.Mode? = nil) -> Key {
    // swiftlint:disable:next force_unwrapping
    Key.diatonic(fifths: fifths, mode: mode)!
}

// A beat-long key at each beat, for each pitch's 12-TET key.
func keyboardScoreNotes(_ notes: [(Int, Pitch)]) -> NoteTable<ScoreTime, NoteNumber> {
    var table = NoteTable<ScoreTime, NoteNumber>()

    for (beat, pitch) in notes {
        table.insert(attack: scoreTime(Number(beat)), duration: scoreDuration(1), pitch: keyboardKey(of: pitch))
    }

    return table
}

// One key per beat, from `start`, for each pitch's 12-TET key.
func keyboardScorePart(_ pitches: [Pitch],
                       from start: Int = 0,
                       name: String) -> Part<ScoreTime, NoteNumber> {
    Part(name: name,
         noteTable: keyboardScoreNotes(pitches.enumerated().map { (start + $0.offset, $0.element) }))
}

// A middle C (60) at 0, lasting a beat, with a figure of one grace note before it.
func keyboardGraceTable(grace: UInt) throws -> NoteTable<ScoreTime, NoteNumber> {
    let gracePitch = try #require(NoteNumber(uintValue: grace))
    let event = try #require(NoteTable<ScoreTime, NoteNumber>.GraceFigure.Event(pitches: [gracePitch]))
    let figure = try #require(NoteTable<ScoreTime, NoteNumber>.GraceFigure(events: [event]))
    let middleC = try #require(NoteNumber(uintValue: 60))
    var table = NoteTable<ScoreTime, NoteNumber>()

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

func later(_ value: Number) -> DirectedDuration<ScoreDuration> {
    DirectedDuration(duration: scoreDuration(value), direction: .forward)
}

func laterWall(_ milliseconds: UInt) -> DirectedDuration<WallDuration> {
    DirectedDuration(duration: wallDuration(milliseconds),
                     direction: milliseconds == 0 ? .same : .forward)
}

// An acciaccatura before the beat on a C4 at 0, in 4/4 with this pickup.
func leadInRendering(pickup: Number?) throws -> Work.Rendering {
    var meterTable = MeterTable()

    try meterTable.insert(scoreTime: 0, meter: #require(Meter(plain: "4/4")))

    if let pickup {
        try meterTable.setPickup(scoreDuration(pickup))
    }

    let part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4], isSlashed: true)))])

    return try renderingWork([part],
                             meterTable: meterTable,
                             rules: InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat))).rendered()
}

func longFermataMark(_ span: ScoreDuration) -> Mark<ScoreTime> {
    // swiftlint:disable:next force_unwrapping
    .fermata(Fermata(shape: .long), span: PositiveDuration(span)!)
}

func loudVelocity() -> Extra {
    Extra(name: Extra.attackVelocity.name, values: [.int(80)])
}

func lowerMordentOrnamentation(written: Pitch?) throws -> ScoreNotes.Ornamentation {
    try ScoreNotes.Ornamentation(ornament: ornament(.mordent, .step(.below, written: written)))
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
    var part = Part<ScoreTime, Frequency>(name: "Sine")

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: 440)

    return try Work(content: .absoluteScore([part], TempoMap(), MeterTable(), makeKeyTable([(0, 2)])))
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
                   pulse: meter("4/4").pulse,
                   isPickup: false,
                   isShort: false,
                   beatStarts: [0])
}

//
// A melody with repeated notes, so the chain branches, and a rest.
//
func makeBranchingTemplate(maximumOrder: Int = 1) throws -> Template {
    let pitches: [Pitch?] = [.c4, .d4, .e4, .c4, .e4, nil, .d4, .c4, .d4, .e4, .f4, .e4, .d4, .c4]
    var rawNotes: [(attack: ScoreTime, duration: ScoreDuration, pitch: Pitch)] = []

    for (index, pitch) in pitches.enumerated() {
        if let pitch {
            rawNotes.append((ScoreTime(integerLiteral: Int64(index)), 1, pitch))
        }
    }

    let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>(maximumOrder: maximumOrder))

    markovChain.analyzer().analyze(sequence: makeExactStates(makeNoteTableSB(rawNotes).extractNoteEvents()))

    return Template(name: "Melody",
                    content: .standardScore(Template.Model(chains: .joint(markovChain))))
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

//
// The state that an exact analysis records of one note.
//
func makeExactState(_ pitch: Pitch,
                    _ duration: Number = 1) -> StandardScoreState {
    StandardScoreState(isRest: false,
                       duration: .absolute(scoreDuration(duration)),
                       pitches: .absolute([Template.Tone(value: pitch, startsTie: false, endsTie: false)]))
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
// A work with a strand generated into a new part at 4 with seed 5.
//
func makeGeneratedStrandWork() throws -> (work: Work, strandID: StrandID, template: Template) {
    let template = try makeBranchingTemplate()
    var work = Work(name: "Tune")

    try work.addPart(name: "Empty")

    let partID = work.partIDs[0]

    let strandID = try work.generateStrand(from: template,
                                           into: .newStrand(name: "", partID: partID),
                                           startingAt: .score(4),
                                           options: makeStrandOptions(),
                                           seed: 5)

    return (work, strandID, template)
}

//
// A pedaler for `notes`, alone in a standard score part at ♩ = 60 (so a whole note lasts 4 s),
// with every attack and release at or after `from` a candidate, and no beat stronger than
// another unless `beatStrength` says so.
//
func makeHarpPedaler(_ notes: [WrittenNote],
                     start: HarpPedals = .allNatural,
                     from: Number? = nil,
                     previousChanges: [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])] = [:],
                     rules: HarpPedalRules = HarpPedalRules(),
                     beatStrength: @escaping (ScoreTime) -> Int = { _ in 0 }) throws -> HarpPedaler<ScoreTime> {
    let part = try renderingPart(notes)
    let fromTime = from.map { scoreTime($0) }
    var attackTimes: Set<Number> = []
    var times: Set<ScoreTime> = []
    var writtenAttacks: [NoteID: ScoreTime] = [:]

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
                           previousChanges: previousChanges,
                           beatStrength: beatStrength,
                           muffles: RenderedHarpMuffles(part.harpMuffles) { 4 * $0.number },
                           rules: rules)
}

//
// One part whose table leaves a gap before 1, plays the flute from 1, returns to the default at 2
// and plays the oboe from 3. The work holds every fixture instrument, Vanilla the default.
//
func makeInstrumentGapWork() -> Work {
    var part = Part<ScoreTime, Pitch>(name: "Winds")

    part.strands[0].noteTable.insert(attack: 0, duration: 4, pitch: .c4)
    part.instrumentTable.insert(time: 1, instrumentID: Fixtures.flute)
    part.instrumentTable.insert(time: 2, instrumentID: nil)
    part.instrumentTable.insert(time: 3, instrumentID: Fixtures.oboe)

    return Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                instruments: Fixtures.instruments,
                defaultInstrumentID: Fixtures.vanilla)
}

//
// A template learned from the seed melody, whose source plays `instrument`.
//
func makeInstrumentedTemplate(_ name: String,
                              playing instrument: Instrument = .vanilla) throws -> Template {
    let instrumentID = InstrumentID()

    return try Template.analyzeNoteEvents(in: Work(name: name,
                                                   content: makeNamedStandardScoreWork(name, Fixtures.seedMelody).content,
                                                   instruments: [instrumentID: instrument],
                                                   defaultInstrumentID: instrumentID),
                                          scope: .all,
                                          maximumOrder: 1,
                                          name: name)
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

func makeKeyboardScoreNotes(_ notes: [(Int, UInt)]) -> NoteTable<ScoreTime, NoteNumber> {
    var table = NoteTable<ScoreTime, NoteNumber>()

    for (attack, noteNumber) in notes {
        // swiftlint:disable:next force_unwrapping
        table.insert(attack: scoreTime(Number(attack)), duration: 1, pitch: NoteNumber(uintValue: noteNumber)!)
    }

    return table
}

func makeKeyboardScoreWork(_ noteNumbers: [UInt]) -> Work {
    var noteTable = NoteTable<ScoreTime, NoteNumber>()

    for (index, noteNumber) in noteNumbers.enumerated() {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: ScoreTime(numberValue: Number(index))!,
                         duration: 1,
                         // swiftlint:disable:next force_unwrapping
                         pitch: NoteNumber(uintValue: noteNumber)!)
    }

    return Work(content: .keyboardScore([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

// Notes one after another from `start`, as (semitone above C4, whole notes).
func makeKeyboardScaleNotes(_ music: [(Int, Number)],
                            from start: Number = 0) -> NoteTable<ScoreTime, NoteNumber> {
    var notes = NoteTable<ScoreTime, NoteNumber>()
    var time = start

    for (semitone, duration) in music {
        notes.insert(attack: scoreTime(time),
                     duration: scoreDuration(duration),
                     pitch: NoteNumber(uintValue: UInt(60 + semitone)).require())

        time += duration
    }

    return notes
}

func makeKeyboardScalePart(_ music: [(Int, Number)],
                           from start: Number = 0,
                           name: String = "Flute") -> Part<ScoreTime, NoteNumber> {
    Part(name: name,
         noteTable: makeKeyboardScaleNotes(music, from: start))
}

func makeKeyDetectionWork(_ parts: [Part<ScoreTime, NoteNumber>],
                          meterTable: MeterTable = MeterTable(),
                          keyTable: KeyTable<ScoreTime> = KeyTable()) -> Work {
    Work(content: .keyboardScore(parts, TempoMap(), meterTable, keyTable))
}

// The plain source part's first attack is at 2.
func makeKeyedSourceWork(_ entries: [(Number, Int)]) throws -> Work {
    try Work(name: "Keyed",
             content: .standardScore([makePlainSourcePart()], TempoMap(), MeterTable(), makeKeyTable(entries)))
}

func makeKeyTable(_ entries: [(Number, Int)]) throws -> KeyTable<ScoreTime> {
    var table = KeyTable<ScoreTime>()

    for (time, fifths) in entries {
        try table.insert(time: scoreTime(time), key: key(fifths))
    }

    return table
}

func makeKeyWork(_ keyTable: KeyTable<ScoreTime>,
                 pitches: [Pitch] = [.c4, .g4]) -> Work {
    var part = Part<ScoreTime, Pitch>(name: "Piano")

    for (index, pitch) in pitches.enumerated() {
        part.strands[0].noteTable.insert(attack: scoreTime(Number(index)), duration: 1, pitch: pitch)
    }

    return Work(content: .standardScore([part], TempoMap(), MeterTable(), keyTable))
}

func makeLockedWorkSB() -> (work: Work, partID: PartID) {
    var part = Part<ScoreTime, Pitch>(name: "Violin")

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

    var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

    work.isLocked = true

    return (work, part.partID)
}

func makeMeteredSourceWork(_ meterTable: MeterTable) -> Work {
    Work(name: "Metered",
         content: .standardScore([makePlainSourcePart()], TempoMap(), meterTable, KeyTable()))
}

//
// One note of length 1 after another, from 0.
//
func makeMelodyWork(_ pitches: [Pitch]) -> Work {
    makeNamedStandardScoreWork("Tune", pitches.enumerated().map { (Number($0), 1, $1) })
}

func makeMeterTable(_ entries: [(Number, String)],
                    pickup: Number = 0) throws -> MeterTable {
    var table = MeterTable()

    for (time, plain) in entries {
        try table.insert(scoreTime: scoreTime(time), meter: meter(plain))
    }

    try table.setPickup(scoreDuration(pickup))

    return table
}

func makeMeterWork(meterTable: MeterTable,
                   tempoMap: TempoMap = TempoMap(),
                   notes attacks: [Number]) throws -> Work {
    var part = Part<ScoreTime, Pitch>(name: "Piano")

    for attack in attacks {
        part.strands[0].noteTable.insert(attack: scoreTime(attack), duration: scoreDuration(frac(1, 8)), pitch: .c4)
    }

    return Work(content: .standardScore([part], tempoMap, meterTable, KeyTable()))
}

func makeNamedStandardScoreWork(_ name: String,
                                _ notes: [(Number, Number, Pitch)]) -> Work {
    var noteTable = NoteTable<ScoreTime, Pitch>()

    for (attack, duration, pitch) in notes {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: ScoreTime(numberValue: attack)!,
                         // swiftlint:disable:next force_unwrapping
                         duration: ScoreDuration(numberValue: duration)!,
                         pitch: pitch)
    }

    return Work(name: name,
                content: .standardScore([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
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

func makeNoteTableSB(_ rawNotes: [(attack: ScoreTime, duration: ScoreDuration, pitch: Pitch)]) -> NoteTable<ScoreTime, Pitch> {
    var ntab = NoteTable<ScoreTime, Pitch>()

    for rawNote in rawNotes {
        ntab.insert(attack: rawNote.attack,
                    duration: rawNote.duration,
                    pitch: rawNote.pitch)
    }

    return ntab
}

func makeNoteTriplesSB(_ noteTable: NoteTable<ScoreTime, Pitch>) -> [NoteTripleSB] {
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
    var noteTable = NoteTable<ScoreTime, Pitch>()

    for (index, pitch) in pitches.enumerated() {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: ScoreTime(numberValue: Number(index))!,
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
                content: .standardScore([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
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
// A standard score-time work: a C4 with a figure before (D5, a sixteenth), a figure after (E4), a
// trill with a written partner (D4), and an arpeggio in group 1; a plain D5; and an E4 in
// group 2.
//
func makeOrnamentedStandardWork() throws -> Work {
    var table = ScoreNotes()

    try table.insert(attack: 0,
                     duration: 1,
                     pitch: .c4,
                     ornamentation: .init(graceBefore: graceFigure([.d5], length: positiveDur(1, 16)),
                                          graceAfter: graceFigure([.e4]),
                                          ornament: ornament(.trill, .step(.above, written: .d4)),
                                          arpeggio: ScoreNotes.Arpeggio(group: 1)))
    table.insert(attack: 1, duration: 1, pitch: .d5)
    try table.insert(attack: 2,
                     duration: 1,
                     pitch: .e4,
                     ornamentation: .init(arpeggio: ScoreNotes.Arpeggio(group: 2)))

    return Work(content: .standardScore([Part(name: "Piano", noteTable: table)], TempoMap(), MeterTable(), KeyTable()))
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
// A recipe that several parts can share.
//
func makePartOptions(order: Int = 1) -> Template.AnyGenerationOptions {
    .standardScore(.init(order: order, length: .duration(24), stopsAtEnd: false, backsOff: true))
}

//
// Two parts holding the same notes, identities and all, which no work may contain.
//
func makePartsSharingNotes() -> (Part<ScoreTime, Pitch>, Part<ScoreTime, Pitch>) {
    var noteTable = NoteTable<ScoreTime, Pitch>()

    noteTable.insert(attack: 0, duration: 1, pitch: .c4)
    noteTable.insert(attack: 1, duration: 1, pitch: .e4)

    return (Part(name: "Violin", noteTable: noteTable),
            Part(name: "Cello", noteTable: noteTable))
}

func makePlainSourcePart() -> Part<ScoreTime, Pitch> {
    var noteTable = NoteTable<ScoreTime, Pitch>()

    for (offset, pitch) in [Pitch.c4, .e4, .g4, .c4].enumerated() {
        noteTable.insert(attack: scoreTime(Number(2 + offset)),
                         // swiftlint:disable:next force_unwrapping
                         duration: ScoreDuration(numberValue: 1)!,
                         pitch: pitch)
    }

    return Part(name: "Piano",
                noteTable: noteTable)
}

func makePlainSourceWork() -> Work {
    Work(name: "Plain",
         content: .standardScore([makePlainSourcePart()], TempoMap(), MeterTable(), KeyTable()))
}

//
// A part for each list of durations, all of repeated C4s.
//
func makePoolWork(_ durations: [[ScoreDuration]]) -> Work {
    let parts = durations.map { durations in
        Part(name: "Part",
             noteTable: assembleNoteTable(durations.map { NoteEvent(pitches: [.c4], duration: $0) }))
    }

    return Work(content: .standardScore(parts, TempoMap(), MeterTable(), KeyTable()))
}

func makePosition(beat: Int?) -> MeterTable.Position {
    MeterTable.Position(bar: 1,
                        beat: beat,
                        offset: .zero,
                        beatLength: beat.map { _ in scoreDuration(frac(1, 4)) })
}

//
// A meter table with one entry, at 0, whose pulse is set by hand unless `customPulse` is `nil`.
//
func makePulsedMeterTable(_ plain: String,
                          _ customPulse: [ScoreDuration]?,
                          pickup: Number = 0) throws -> MeterTable {
    var table = MeterTable()

    try table.insert(scoreTime: 0, meter: meter(plain), customPulse: customPulse)
    try table.setPickup(scoreDuration(pickup))

    return table
}

// A renderer of these standard score parts at ♩ = 60.
func makeRenderer(_ parts: [Part<ScoreTime, Pitch>],
                  rules: InterpretationRules? = nil,
                  meterTable: MeterTable = MeterTable(),
                  keyTable: KeyTable<ScoreTime> = KeyTable(),
                  harpNoteIDs: Set<NoteID> = []) -> Renderer<ScoreTime, Pitch> {
    Renderer(parts: parts,
             workRules: rules,
             clock: RenderingClock(tempoMap: TempoMap(defaultTempo: Tempo(60)),
                                   meterTable: meterTable,
                                   keyTable: keyTable),
             harpNoteIDs: harpNoteIDs)
}

//
// Down at 1, re-pedaled at 3, up at 5.
//
func makeRepedaledPedalTable() -> PedalTable<ScoreTime> {
    var table = PedalTable<ScoreTime>()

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
    var noteTable = NoteTable<ScoreTime, Pitch>()

    for (attack, duration, pitch) in [(0, 1, Pitch.c4), (1, 1, .d4), (6, 1, .e4), (7, 1, .f4), (9, 4, .g4)] as [(Number, Number, Pitch)] {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: ScoreTime(numberValue: attack)!,
                         duration: scoreDuration(duration),
                         pitch: pitch)
    }

    return Work(name: "Tune",
                content: .standardScore([Part(name: "Flute", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

func makeRuledWork() -> Work {
    var part = Part<ScoreTime, Pitch>(name: "Violin",
                                      interpretationRules: ruledPartRules())

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
    part.markTable.insert(time: 1, mark: .caesura(nil))

    return Work(name: "Ruled",
                content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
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
    part.instrumentTable.insert(time: scoreTime(1), instrumentID: instrumentID)
    part.panMap.insert(time: .zero, pan: Pan(horizontal: 30))
    part.panMap.insert(time: scoreTime(1), pan: Fixtures.leftPan)

    var tempoMap = TempoMap()

    tempoMap.insert(scoreTime: .zero, tempo: Tempo(120))
    tempoMap.insert(scoreTime: scoreTime(1), tempo: Fixtures.slowTempo)

    return Work(name: "Tune",
                content: .standardScore([part], tempoMap, MeterTable(), KeyTable()),
                instruments: Fixtures.instruments,
                defaultInstrumentID: Fixtures.vanilla)
}

func makeStandardScoreBody(_ parts: [Part<ScoreTime, Pitch>]) throws -> Work.ScoreBody<Pitch> {
    let work = Work(content: .standardScore(parts, TempoMap(), MeterTable(), KeyTable()))

    return try #require(work.content.body as? Work.ScoreBody<Pitch>)
}

//
// A note table snapshot of one note: `startPitch` gliding to `endPitch` (by default, a C4 that
// doesn't glide).
//
func makeStandardScoreNote(attack: Number,
                           duration: Number,
                           startPitch: Pitch = .c4,
                           endPitch: Pitch? = nil) throws -> NoteTable<ScoreTime, Pitch>.Note {
    var table = NoteTable<ScoreTime, Pitch>()

    table.insert(attack: scoreTime(attack),
                 duration: scoreDuration(duration),
                 startPitch: startPitch,
                 endPitch: endPitch ?? startPitch)

    return try #require(table.first)
}

func makeStandardScoreWork(_ notes: [(Number, Number, Pitch)]) -> Work {
    var noteTable = NoteTable<ScoreTime, Pitch>()

    for (attack, duration, pitch) in notes {
        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: ScoreTime(numberValue: attack)!,
                         // swiftlint:disable:next force_unwrapping
                         duration: ScoreDuration(numberValue: duration)!,
                         pitch: pitch)
    }

    return Work(content: .standardScore([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))
}

func makeStrandOptions(order: Int = 1) -> Template.AnyGenerationOptions {
    .standardScore(.init(order: order, length: .noteCount(12), stopsAtEnd: false, backsOff: true))
}

//
// Notes from 2 to 6, where the meter changes at 4, the key at 3, and the tempo steps at 3 and
// ramps from 4 to 8.
//
func makeTableCopyingSource() throws -> Work {
    var part = Part<ScoreTime, Pitch>(name: "Piano")
    var tempoMap = TempoMap()

    part.strands[0].noteTable.insert(attack: 2, duration: 2, pitch: .c4)
    part.strands[0].noteTable.insert(attack: 4, duration: 2, pitch: .d4)

    tempoMap.insert(scoreTime: 0, tempo: Tempo(96))
    tempoMap.insert(scoreTime: 3, tempo: Tempo(96))
    tempoMap.insert(scoreTime: 3, tempo: Tempo(72))
    tempoMap.insert(scoreTime: 4, tempo: Tempo(80))
    tempoMap.insert(scoreTime: 8, tempo: Tempo(160))

    return try Work(content: .standardScore([part],
                                            tempoMap,
                                            makeMeterTable([(0, "4/4"), (4, "3/4")]),
                                            makeKeyTable([(0, 1), (3, 2)])))
}

//
// A score-time table rule, applying to every kind of table and opting none in by default, with no
// note time ranges unless given.
//
func makeTableRule(applyTo: TransformTargets = .all,
                   alsoCarry: TransformTargets = [],
                   noteTimeRange: ClosedRange<ScoreTime>? = nil,
                   strandRanges: [ClosedRange<ScoreTime>?]? = nil,
                   strandSelections: [Work.StrandSelection?]) -> Part<ScoreTime, Pitch>.TableRule {
    Part.TableRule(alsoCarry: alsoCarry,
                   applyTo: applyTo,
                   noteTimeRange: noteTimeRange,
                   strandRanges: strandRanges ?? strandSelections.map { _ in nil },
                   strandSelections: strandSelections)
}

func makeTempoWork(_ tempoMap: TempoMap,
                   notes: [(attack: Number, duration: Number)]) -> Work {
    var part = Part<ScoreTime, Pitch>(name: "Piano")

    for note in notes {
        part.strands[0].noteTable.insert(attack: scoreTime(note.attack), duration: scoreDuration(note.duration), pitch: .c4)
    }

    return Work(content: .standardScore([part], tempoMap, MeterTable(), KeyTable()))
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
func makeTransposingWork() throws -> (Work, Part<ScoreTime, Pitch>) {
    var part = Part<ScoreTime, Pitch>(name: "Clarinet")

    part.instrumentTable.insert(time: 4, instrumentID: instrumentID("ClarinetA"))
    part.instrumentTable.insert(time: 8, instrumentID: Fixtures.flute)

    var instruments = try makeTransposingInstruments()

    instruments[Fixtures.vanilla] = instruments[instrumentID("ClarinetBb")]

    let work = try Work(content: .standardScore([part], TempoMap(), MeterTable(), makeKeyTable([(0, 0), (6, 2)])),
                        instruments: instruments,
                        defaultInstrumentID: Fixtures.vanilla)

    return (work, part)
}

func makeTransposingWork(_ part: Part<ScoreTime, Pitch>,
                         keys: [(Number, Int)]) throws -> Work {
    try Work(content: .standardScore([part], TempoMap(), MeterTable(), makeKeyTable(keys)),
             instruments: makeTransposingInstruments(),
             defaultInstrumentID: Fixtures.vanilla)
}

func makeTransposition(_ stringValue: String) throws -> Instrument.Transposition {
    try Instrument.Transposition(stringValue: stringValue)
}

func makeTwoHandPiano() -> Part<ScoreTime, Pitch> {
    var rightHand = NoteTable<ScoreTime, Pitch>()
    var leftHand = NoteTable<ScoreTime, Pitch>()
    var leftDynamics = DynamicMap<ScoreTime>()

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
func markedPart() -> Part<ScoreTime, Pitch> {
    var part = Part<ScoreTime, Pitch>(name: "Test")

    part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
    part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .d4)
    part.strands[0].noteTable.insert(attack: 4, duration: 1, pitch: .e4)
    part.markTable.insert(time: 1, mark: longFermataMark(scoreDuration(frac(1, 2))))
    part.markTable.insert(time: 2, mark: .caesura(nil))

    return part
}

func markedPartRules() -> InterpretationRules {
    InterpretationRules(arpeggio: ArpeggioRules(direction: .down), caesura: positiveSeconds(1))
}

// A quarter-note fermata at 1 and a caesura at 2.
func markedTable() -> MarkTable<ScoreTime> {
    var table = MarkTable<ScoreTime>()

    table.insert(time: 1, mark: fermataMark(scoreDuration(frac(1, 4))))
    table.insert(time: 2, mark: .caesura(nil))

    return table
}

// The markings a C4 with this ornamentation and these extras has.
func markings(_ ornamentation: ScoreNotes.Ornamentation? = nil,
              extras: Extras? = nil) throws -> Set<Work.Scope.Marking> {
    let part = try renderingPart([WrittenNote(0, frac(1, 4), .c4, extras: extras, ornamentation)])
    let note = try #require(part.strands[0].noteTable.first)

    return Set(Work.Scope.Marking.allCases.filter { $0.isOn(note) })
}

// A tremolo of sixteenth notes on one pitch.
func measuredTremolo() -> ScoreNotes.Ornamentation {
    ScoreNotes.Ornamentation(ornament: ScoreNotes.Ornament(sign: .tremolo(.measured(2)), partner: .repeat))
}

func meter(_ plain: String) -> Meter {
    // swiftlint:disable:next force_unwrapping
    Meter(plain: plain)!
}

// Whether any of these settings, after the first, moves two pedals or more with one foot.
func movesTwoPedalsOnOneFoot(_ entries: [(time: ScoreTime, pedals: HarpPedals)]) -> Bool {
    zip(entries, entries.dropFirst()).contains { before, after in
        let changes = after.pedals.changes(from: before.pedals)

        return [HarpPedals.Foot.left, .right].contains { changes.letters(on: $0).count > 1 }
    }
}

//
// `HarpPedalFixture.makePart()` (notes at 0, 2 and 4, C4 to B4), with a bass muffle at 1 and
// a muffle of the D3 and A3 strings at 3.
//
func muffledHarpPart() throws -> Part<ScoreTime, Pitch> {
    var part = HarpPedalFixture.makePart()

    part.harpMuffles.insert(time: 1, muffle: .bassWire)
    try part.harpMuffles.insert(time: 3, muffle: HarpMuffle(parsing: "D3 A3"))

    return part
}

//
// A harp muffle table with a bass muffle at 1/2 and an all-strings muffle at 3/2.
//
func muffleTable() -> HarpMuffleTable<ScoreTime> {
    var table = HarpMuffleTable<ScoreTime>()

    table.insert(time: scoreTime(frac(1, 2)), muffle: .bassWire)
    table.insert(time: scoreTime(frac(3, 2)), muffle: .all)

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
func ornament(_ sign: ScoreNotes.Ornament.Sign?,
              _ partner: ScoreNotes.Ornament.Partner,
              _ execution: ScoreNotes.OrnamentExecution? = nil) throws -> ScoreNotes.Ornament {
    try #require(ScoreNotes.Ornament(sign: sign,
                                     partner: partner,
                                     execution: execution))
}

//
// The pitches of each part's first strand.
//
func partPitches(of work: Work) -> [[Pitch]] {
    standardScoreParts(of: work).map { $0.strands[0].noteTable.map(\.startPitch) }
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

    try work.pedalHarpPart(work.partIDs[0], from: from.map { .score(scoreTime($0)) })

    return try PedaledTable(harpPedals: #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)).harpPedals,
                            work: work)
}

func pedalLevel(_ numerator: Int,
                _ denominator: Int) -> Pedal.Level {
    Pedal.Level(Number(numerator: numerator, denominator: denominator))
}

func pianoFrequency(of noteNumber: NoteNumber) -> Frequency {
    KeyboardToAbsolutePitchConverter().convert(noteNumber).require()
}

// The pitches of a work in any pitch notation, in order of attack.
func pitchTexts(_ work: Work) -> [String] {
    func texts(of body: some Work.Body) -> [String] {
        body.parts.flatMap(\.strands).flatMap(\.noteTable).map { "\($0.startPitch)" }
    }

    return texts(of: work.content.body)
}

// A renderer's notes as plain numbers, ordered by start, then pitch.
func plainNotes(_ notes: [Renderer<ScoreTime, Pitch>.Note]) -> [RenderedNote] {
    notes.map { RenderedNote($0.start, $0.end - $0.start, $0.startPitch, $0.endPitch) }
        .sorted { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
}

// A positive score duration of `numerator / denominator` whole notes.
func positiveDur(_ numerator: Int,
                 _ denominator: Int = 1) -> PositiveDuration<ScoreDuration> {
    // swiftlint:disable:next force_unwrapping
    PositiveDuration(scoreDuration(frac(numerator, denominator)))!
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

func quarterFermataMark(_ quarters: Int) -> Mark<ScoreTime> {
    .fermata(Fermata(), span: positiveDur(quarters, 4))
}

func quarterNote(_ attack: Number,
                 _ pitch: Pitch) -> WrittenNote {
    WrittenNote(attack, frac(1, 4), pitch)
}

//
// Chords of random pitches, an eighth note each, crowded enough that many force two pedals of one
// foot at once: the same notes for the same `seed`.
//
func randomHarpNotes(seed: Int,
                     stepCount: Int) throws -> [WrittenNote] {
    var state = UInt64(seed) &* 0x9e3779b97f4a7c15 | 1

    func random(_ count: Int) -> Int {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17

        return Int(state % UInt64(count))
    }

    return try (0..<stepCount).flatMap { step in
        try (0...random(4)).map { _ in
            let name = "\(Array("DCBEFGA")[random(7)])\(["♭", "", "♯"][random(3)])4"

            return try WrittenNote(frac(step, 8), frac(1, 8), #require(Pitch(plain: name)))
        }
    }
}

// The rendered notes of a one-part standard score-time work of these notes.
func render(_ notes: [WrittenNote],
            rules: InterpretationRules? = nil,
            meterTable: MeterTable = MeterTable(),
            keyTable: KeyTable<ScoreTime> = KeyTable()) throws -> [RenderedNote] {
    let work = try renderingWork([renderingPart(notes)],
                                 meterTable: meterTable,
                                 keyTable: keyTable,
                                 rules: rules)

    return try #require(renderedNotes(work.rendered()).first)
}

// The rendered notes of each part of a standard score rendering, ordered by start, then pitch.
func renderedNotes(_ rendering: Work.Rendering) throws -> [[RenderedNote]] {
    guard case let .standardScore(parts, _, _, _) = rendering.work.content.cases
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

    guard case let .standardScore(parts, _, _, _) = try work.rendered().work.content.cases
    else { throw Work.Error.unsupportedStandardConversion }

    return try #require(parts.first).strands[0].noteTable
        .sorted { ($0.attack, $0.startPitch) < ($1.attack, $1.startPitch) }
        .map { ($0.startPitch, $0.extras?.contains(.ornamentNote) ?? false) }
}

// A rendered work's notes, by part, then by strand, each strand in time order.
func renderedStrandNotes(_ rendering: Work.Rendering) throws -> [[[RenderedNote]]] {
    guard case let .standardScore(parts, _, _, _) = rendering.work.content.cases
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

// When a score time sounds in a rendered work, in seconds, rounded to the millisecond.
func renderedWallSeconds(_ rendering: Work.Rendering,
                         at time: Number) throws -> Number {
    let tempoMap = try #require(rendering.work.tempoMap)
    let seconds = TimeConverter(tempoMap: tempoMap).wallTime(at: scoreTime(time)).numberValue

    return round(seconds * 1_000) / 1_000
}

// A standard score part of these notes, with these rules.
func renderingPart(_ notes: [WrittenNote],
                   rules: InterpretationRules? = nil) throws -> Part<ScoreTime, Pitch> {
    var table = ScoreNotes()

    for note in notes {
        try table.insert(attack: scoreTime(note.attack),
                         duration: scoreDuration(note.duration),
                         startPitch: note.pitch,
                         endPitch: note.endPitch ?? note.pitch,
                         extras: note.extras,
                         ornamentation: note.ornamentation)
    }

    return Part(name: "Part", noteTable: table, interpretationRules: rules)
}

// A standard score-time work at ♩ = 60 of these parts.
// A part with one strand of written notes per element of `strands`, in order.
func renderingStrandedPart(_ strands: [[WrittenNote]]) throws -> Part<ScoreTime, Pitch> {
    try Part(name: "Stranded",
             strands: strands.map { try Strand(noteTable: renderingPart($0).strands[0].noteTable) })
}

func renderingWork(_ parts: [Part<ScoreTime, Pitch>],
                   meterTable: MeterTable = MeterTable(),
                   keyTable: KeyTable<ScoreTime> = KeyTable(),
                   rules: InterpretationRules? = nil) -> Work {
    Work(content: .standardScore(parts, TempoMap(defaultTempo: Tempo(60)), meterTable, keyTable),
         interpretationRules: rules)
}

// A standard score-time work at ♩ = 60 of one part with these notes.
func renderingWork(notes: [WrittenNote]) throws -> Work {
    try renderingWork([renderingPart(notes)])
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

// The work of `harpWork` with its part pedaled, respelling allowed, from `time` on if given.
func respelledHarpWork(_ notes: [WrittenNote],
                       from time: Number? = nil) throws -> Work {
    var work = try harpWork(notes)

    try work.pedalHarpPart(work.partIDs[0],
                           from: time.map { .score(scoreTime($0)) },
                           allowingRespelling: true)

    return work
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
// Each pitch's notes' releases, in attack order, of `part` alone in a standard score-time work at this
// tempo, rendered with harp strings ringing.
//
func ringingReleases(_ part: Part<ScoreTime, Pitch>,
                     tempo: UInt = 60) throws -> [Pitch: [Number]] {
    let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(tempo)), MeterTable(), KeyTable()))

    return try ringingReleases(of: work.rendered(options: RenderingOptions(letsHarpStringsRing: true)).work)
}

//
// Each pitch's notes' releases, in attack order, in the first part of `work`.
//
func ringingReleases(of work: Work) throws -> [Pitch: [Number]] {
    let part = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))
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
                     notes: [WrittenNote] = []) throws -> Part<ScoreTime, Pitch> {
    var part = try harpPart([WrittenNote(0, frac(1, 4), .f2)] + notes,
                            entries: [(0, ""), (1, "F♯")])

    for muffle in muffles {
        try part.harpMuffles.insert(time: scoreTime(muffle.time), muffle: HarpMuffle(parsing: muffle.text))
    }

    return part
}

func rollArpeggio(_ anchor: ArpeggioAnchor) -> ScoreNotes.Arpeggio {
    ScoreNotes.Arpeggio(group: 1,
                        execution: ScoreNotes.ArpeggioExecution(spread: .perTone(positiveDur(1, 32)),
                                                                anchor: anchor))
}

//
// A part of two strands, each with one note of the same roll, group 1.
//
func rolledAcrossStrandsPart() throws -> Part<ScoreTime, Pitch> {
    let upper = try renderingPart([WrittenNote(0, 1, .c5, rollOrnamentation(group: 1))])
    let lower = try renderingPart([WrittenNote(0, 1, .c3, rollOrnamentation(group: 1))])

    return Part(name: "Keys", strands: [upper.strands[0], lower.strands[0]])
}

func rolledAcrossStrandsPart(in work: Work,
                             at index: Int = 0) throws -> Part<ScoreTime, Pitch> {
    try #require(work.part(work.partIDs[index], as: Part<ScoreTime, Pitch>.self))
}

//
// Where each pitch starts once the harp chords of a part of these strands are rolled.
//
func rolledHarpChordStarts(_ strands: [[WrittenNote]],
                           rules: InterpretationRules? = nil) throws -> [Pitch: Number] {
    let part = try renderingStrandedPart(strands)
    var renderer = makeRenderer([part],
                                rules: rules,
                                harpNoteIDs: allNoteIDs(of: part))

    renderer.rollHarpChords()

    return Dictionary(uniqueKeysWithValues: zip(renderer.sources.map(\.startPitch), renderer.starts))
}

// A rolled chord tone, a thirty-second apart.
func rollOrnamentation(group: ArpeggioGroup = 1,
                       direction: ArpeggioDirection? = nil,
                       anchor: ArpeggioAnchor? = nil) -> ScoreNotes.Ornamentation {
    ScoreNotes.Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: group,
                                                           direction: direction,
                                                           execution: ScoreNotes.ArpeggioExecution(spread: .perTone(positiveDur(1, 32)),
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

func setStandardScoreNotes(of strandID: StrandID,
                           in work: inout Work,
                           _ edit: (inout NoteTable<ScoreTime, Pitch>) throws -> Void) throws {
    guard case let .standardScore(originalParts, tempoMap, meterTable, keyTable) = work.content.cases
    else { throw Work.Error.pitchNotationMismatch(expected: .standard) }

    var parts = originalParts

    for index in parts.indices {
        try parts[index].modifyStrand(strandID) { strand in Result { try edit(&strand.noteTable) } }?.get()
    }

    try work.replaceContent(with: .standardScore(parts, tempoMap, meterTable, keyTable))
}

// An ornamentation of one slashed grace note of this pitch.
func slashedGrace(_ pitch: Pitch) throws -> ScoreNotes.Ornamentation {
    try ScoreNotes.Ornamentation(graceBefore: graceFigure([pitch], isSlashed: true))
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
func slurIDs(in strand: Strand<ScoreTime, Pitch>) -> Set<String> {
    strand.noteTable.slurIDs
}

// The slur markers on each note of `strand`, in time order.
func slurMarkers(in strand: Strand<ScoreTime, Pitch>) -> [[Extra.Name]] {
    let names = [Extra.slurStart.name, Extra.slurEnd.name]

    return strand.noteTable.map { note in
        (note.extras?.elements ?? []).map(\.name).filter(names.contains)
    }
}

// The slur markers on each note of `table`, by note.
func slurMarkersByNote(_ table: NoteTable<ScoreTime, Pitch>) -> [NoteID: [String]] {
    let names = [Extra.slurStart.name, Extra.slurEnd.name]

    return Dictionary(uniqueKeysWithValues: table.notes.map { note in
        (note.noteID, (note.extras?.elements ?? []).map(\.name).filter(names.contains).map(\.stringValue))
    })
}

//
// The slur IDs on `note`'s slur halves, in the order its extras hold them (by name).
//
func slurValues(_ note: NoteTable<ScoreTime, Pitch>.StoredNote) -> [String] {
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
    var melody = NoteTable<ScoreTime, Pitch>()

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

    return Work(content: .standardScore([violin],
                                        TempoMap(),
                                        MeterTable(),
                                        KeyTable()),
                instruments: Fixtures.instruments,
                defaultInstrumentID: Fixtures.vanilla)
}

func sortedJointStates(of template: Template) throws -> [Template.State<ScoreTime, Pitch>] {
    guard case let .standardScore(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try #require(model.chains.chain(for: .joint)).states.sorted()
}

func sortedStandardScoreStates(of template: Template,
                               _ role: Template.ChainRole) throws -> [Template.State<ScoreTime, Pitch>] {
    guard case let .standardScore(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return try #require(model.chains.chain(for: role)).states.sorted()
}

// An empty strand written on staff `staff`, with `clef` as its export clef.
func staffStrand(_ staff: Int,
                 _ clef: String?) -> Strand<ScoreTime, Pitch> {
    let staffExtra = Extra(name: Extra.exportStaff.name, values: [.int(staff)])
    let clefExtra = clef.map { Extra(name: Extra.exportClef.name, values: [.string($0)]) }

    return Strand(noteTable: NoteTable(),
                  extras: Extras(elements: [staffExtra] + [clefExtra].compactMap(\.self)))
}

func standardScoreChain(of template: Template,
                        _ role: Template.ChainRole) throws -> MarkovChain<Template.State<ScoreTime, Pitch>> {
    switch template.content {
    case let .standardScore(model):
        return try #require(model.chains.chain(for: role))

    default:
        throw Template.Error.incompatibleOptions
    }
}

func standardScoreModel(of template: Template) throws -> Template.Model<ScoreTime, Pitch> {
    guard case let .standardScore(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return model
}

func standardScoreNoteEvents(of work: Work) throws -> [NoteEvent<ScoreTime, Pitch>] {
    try standardScoreNoteTable(of: work).extractNoteEvents()
}

func standardScoreNoteEventsOrEmpty(of work: Work) -> [NoteEvent<ScoreTime, Pitch>] {
    guard case let .standardScore(parts, _, _, _) = work.content.cases
    else { return [] }

    return parts.first?.strands[0].noteTable.extractNoteEvents() ?? []
}

func standardScoreNoteTable(of work: Work) throws -> NoteTable<ScoreTime, Pitch> {
    guard case let .standardScore(parts, _, _, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try #require(parts.first).strands[0].noteTable
}

func standardScoreNoteTriples(of work: Work) throws -> [NoteTripleSB] {
    guard case let .standardScore(parts, _, _, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteTriplesSB(#require(parts.first).strands[0].noteTable)
}

func standardScoreParts(of work: Work) -> [Part<ScoreTime, Pitch>] {
    guard case let .standardScore(parts, _, _, _) = work.content.cases
    else { return [] }

    return parts
}

func standardScorePitches(of work: Work) throws -> [Pitch] {
    guard case let .standardScore(parts, _, _, _) = work.content.cases
    else { throw Template.Error.incompatibleOptions }

    return try makeNoteTriplesSB(#require(parts.first).strands[0].noteTable).map(\.pitch)
}

func standardScoreStates(of template: Template,
                         _ role: Template.ChainRole) throws -> [Template.State<ScoreTime, Pitch>] {
    try standardScoreChain(of: template, role).states
}

func standardScoreStrand(_ strandID: StrandID,
                         in work: Work) throws -> Strand<ScoreTime, Pitch> {
    try #require(standardScoreParts(of: work).lazy.compactMap { $0.strand(strandID) }.first)
}

//
// Each transition of the chain with `role`, by its source and target, with its weight.
//
func standardScoreTransitions(of template: Template,
                              _ role: Template.ChainRole) throws -> [String: UInt] {
    guard case let .standardScore(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    var result: [String: UInt] = [:]

    try #require(model.chains.chain(for: role)).forEach { transition in
        result["\(transition.source) → \(transition.target)"] = transition.weight
    }

    return result
}

func standardScoreVocabulary(of template: Template) throws -> Template.Vocabulary<ScoreTime, Pitch> {
    guard case let .standardScore(model) = template.content
    else { throw Template.Error.incompatibleOptions }

    return model.vocabulary
}

func transitions(of template: Template,
                 _ role: Template.ChainRole) throws -> [MarkovChain<StandardScoreState>.Transition] {
    var result: [MarkovChain<StandardScoreState>.Transition] = []

    try #require(standardScoreModel(of: template).chains.chain(for: role)).forEach { result.append($0) }

    return result
}

//
// Every note's attack and spelled pitch after conversion to standard pitch, across all
// strands.
//
func standardSpellings(of work: Work) throws -> Set<String> {
    let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .standard))

    guard case let .standardScore(parts, _, _, _) = converted.content.cases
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

// The stored note of a whole note of this pitch and ornamentation.
func storedScoreNote(_ pitch: Pitch,
                     _ ornamentation: ScoreNotes.Ornamentation) throws -> ScoreNotes.StoredNote {
    try #require(renderingPart([WrittenNote(0, 1, pitch, ornamentation)]).strands[0].noteTable.notes.first)
}

//
// When a harp's pedals are set for this pitch at 0, D4 at 1/2, a strong beat, and C♯4 at 1.
//
func strongBeatEntryTimes(after pitch: Pitch) throws -> [ScoreTime] {
    let notes = [quarterNote(0, pitch),
                 quarterNote(frac(1, 2), .d4),
                 quarterNote(1, "C♯4")]

    return try makeHarpPedaler(notes) { $0 == scoreTime(frac(1, 2)) ? 4 : 0 }.entries().map(\.time)
}

func summary(of table: MeterTable) -> [String] {
    table.map { "\($0.meter.plain)@\($0.scoreTime.numberValue.simplified)" }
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

// A score-to-score note converter that swaps C4 and G4 and doubles every length.
func swappingNoteConverter() -> ScoreNotes.Converter<ScoreTime, Pitch> {
    ScoreNotes.Converter(pitch: swapCAndG) { scoreDuration($0.numberValue * 2) }
}

//
// The traced notes of `part`, rendered alone in a standard score-time work at ♩ = 60.
//
func tracedNotes(_ part: Part<ScoreTime, Pitch>) throws -> [Work.TracedNote<ScoreTime, Pitch>] {
    try #require(renderingWork([part]).tracedRendering().tracedNotes(partID: part.partID, as: Part<ScoreTime, Pitch>.self))
}

// A figure before (D5, a sixteenth), a figure after (E4, taking a quarter of the note), a
// trill with a written partner (D4), and a fermata adding a quarter.
func transformableOrnamentation() throws -> ScoreNotes.Ornamentation {
    try ScoreNotes.Ornamentation(graceBefore: graceFigure([.d5], length: positiveDur(1, 16)),
                                 graceAfter: graceFigure([.e4], execution: ScoreNotes.GraceExecution(fromMain: .share(proportion(1, 4)))),
                                 ornament: ornament(.trill, .step(.above, written: .d4)),
                                 fermata: Fermata(execution: FermataExecution(hold: .added(positiveDur(1, 4)))))
}

func trillOrnamentation(written: Pitch?) throws -> ScoreNotes.Ornamentation {
    try ScoreNotes.Ornamentation(ornament: ornament(.trill, .step(.above, written: written)))
}

// A C4 half note at 0, with this fermata, and a D4 half note after it.
func twoNotePart(_ fermata: Fermata<ScoreTime>? = nil) throws -> Part<ScoreTime, Pitch> {
    try renderingPart([WrittenNote(0, frac(1, 2), .c4, fermata.map { ScoreNotes.Ornamentation(fermata: $0) }),
                       WrittenNote(frac(1, 2), frac(1, 2), .d4)])
}

// The kinds of the playability issues of a violin part of these notes.
func violinIssueKinds(_ notes: [WrittenNote]) throws -> [Work.PlayabilityIssue.Kind] {
    try PlayabilityFixture.issues([PlayabilityFixture.part(notes,
                                                           instrumentID: PlayabilityFixture.violin)]).map(\.kind)
}

// The violin's two strands: "Melody", then "Copies".
func violinStrandIDs(_ work: Work) -> (StrandID, StrandID) {
    let strands = violinStrands(work)

    return (strands[0].strandID, strands[1].strandID)
}

func violinStrands(_ work: Work) -> [Strand<ScoreTime, Pitch>] {
    // swiftlint:disable:next force_unwrapping
    work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)!.strands
}

func wallAttacks(of work: Work) throws -> [Double] {
    guard case let .standardScore(parts, tempoMap, _, _) = work.content.cases
    else { throw Work.Error.timeBasisMismatch(expected: .score) }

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
// A rendered score-time work's clock: its times in seconds, from its tempo map, as the harp pedal
// checks hear it.
//
func wallSeconds(_ rendered: Work) -> (ScoreTime) -> Number {
    let converter = TimeConverter(tempoMap: rendered.tempoMap ?? TempoMap())

    return { converter.wallTime(at: $0).numberValue }
}

func wallTime(_ milliseconds: UInt) -> WallTime {
    WallTime(uintValue: milliseconds * 1_000)! // swiftlint:disable:this force_unwrapping
}

func workJSONObject(_ work: Work) throws -> [String: Any] {
    try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(work)) as? [String: Any])
}

//
// How many players each part of a work is written for.
//
func players(in work: Work) -> [Players] {
    func players(of body: some Work.Body) -> [Players] {
        body.parts.map(\.players)
    }

    return players(of: work.content.body)
}

//
// A mark that rolls its note with the others in `group`.
//
func rollMark(_ group: ArpeggioGroup = 1) -> ScoreNotes.Ornamentation? {
    ScoreNotes.Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: group))
}
