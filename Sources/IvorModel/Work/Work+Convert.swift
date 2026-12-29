// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Returns a new work with this work’s content converted to the provided time basis and pitch
    /// notation, or `nil` if this work already has both, so there is nothing to convert.
    ///
    /// Like ``warped(appliesFermataHolds:)``, the new work has a fresh ``Work/workID``, is
    /// unlocked, and keeps this work’s ``Work/name``, ``Work/smpteStartTime``, ``Work/info``,
    /// ``Work/extras``, ``Work/interpretationRules``, ``Work/targetGrade``,
    /// ``Work/instrumentChangeTime``, ``Work/instruments``, ``Work/defaultInstrumentID`` and
    /// ``Work/realizations``; its parts keep their IDs, extras, interpretation rules, target
    /// grades and players. Marks and ornamentation convert with the notes: a
    /// time-basis conversion converts each written length at the tempo where it starts, and a
    /// pitch-notation conversion converts grace and written partner pitches with the note’s own.
    /// With `dropsUnconvertibleNotes`, a grace figure or ornament with a pitch that can’t be
    /// converted is dropped on its own, and the note keeps the rest. A written partner that would
    /// land on or past its note’s pitch is dropped, so the partner follows its rule.
    ///
    /// Converting to standard pitch spells each part’s strands as one sequence, alongside every
    /// other part, as ``respell(scope:alongside:)`` does with every part as companions. A
    /// companion only fills the context: a pitch that can’t be converted fails, or is dropped
    /// from, the part that holds it.
    ///
    /// Converting between pitch notations keeps the tempo map, meter table and key table.
    /// Converting between time bases converts the key table’s times with the notes. Score time to
    /// wall time drops the tempo map and meter table, and wall time to score time starts them out
    /// empty.
    ///
    /// Fermatas and caesuras are kept as signs by default, for playback to realize. With
    /// `appliesFermataHolds`, a time-basis conversion first turns their holds and pauses into time
    /// — the tempo slowing over each hold in a score-time work, as
    /// ``RenderingOptions/FermataMode/tempoChanges`` does, or time inserted in a wall work — and
    /// then removes them (see ``rendered(options:)``).
    ///
    /// Always permitted, even on a locked work: this returns an independent copy rather than
    /// mutating `self`, so ``Work/isLocked`` does not apply.
    ///
    /// - Parameter timeBasis:                  The time basis to which to convert.
    /// - Parameter pitchNotation:              The pitch notation to which to convert. Use
    ///                                         `PitchNotation.isConversionSupported(to:)` to check
    ///                                         that converting this work’s pitch notation to it is
    ///                                         supported.
    /// - Parameter context:                    The conversion dependencies. Defaults to `.default`
    ///                                         (piano layout, 12-EDO, A4 = 440 Hz).
    /// - Parameter dropsUnconvertibleNotes:    Whether to leave out of the new work any note
    ///                                         whose start or end pitch has no counterpart in
    ///                                         `pitchNotation`, rather than throwing. Defaults to
    ///                                         `false`.
    /// - Parameter appliesFermataHolds:        Whether a time-basis conversion turns fermata holds
    ///                                         and caesura pauses into time and removes their
    ///                                         signs. Defaults to `false`.
    ///
    /// - Returns:  The converted work, or `nil` if this work already has `timeBasis` and
    ///             `pitchNotation`.
    ///
    /// - Throws:   ``Work/Error/unsupportedPitchConversion(from:to:)`` if converting this work’s
    ///             pitch notation to `pitchNotation` is not supported;
    ///             ``Work/Error/unsupportedStandardConversion`` if the context’s tuning system
    ///             does not support standard pitch notation and the conversion requires it;
    ///             ``Work/Error/invalidKeyboardLayout(_:)`` if the context’s keyboard layout can’t
    ///             be used for the conversion or is invalid in the context’s tuning system;
    ///             ``Work/Error/unconvertiblePitch(partID:)`` if a note’s pitch has no counterpart
    ///             in `pitchNotation` and `dropsUnconvertibleNotes` is `false`; other
    ///             ``Work/Error`` cases for other missing context dependencies.
    public func convert(timeBasis: TimeBasis,
                        pitchNotation: PitchNotation,
                        context: ConvertContext = .default,
                        dropsUnconvertibleNotes: Bool = false,
                        appliesFermataHolds: Bool = false) throws(Error) -> Work? {
        guard self.timeBasis != timeBasis
              || self.pitchNotation != pitchNotation
        else { return nil }

        guard self.pitchNotation == pitchNotation
              || self.pitchNotation.isConversionSupported(to: pitchNotation)
        else { throw Error.unsupportedPitchConversion(from: self.pitchNotation,
                                                      to: pitchNotation) }

        var newContent = content

        if appliesFermataHolds,
           newContent.timeBasis != timeBasis {
            newContent = applyingTimeline(mode: .tempoChanges).work.content
        }

        if newContent.timeBasis != timeBasis {
            newContent = Self._convertTimeBasis(of: newContent,
                                                to: timeBasis)
        }

        if newContent.pitchNotation != pitchNotation {
            do {
                newContent = try Self._convertPitchNotation(of: newContent,
                                                            to: pitchNotation,
                                                            with: context,
                                                            dropsUnconvertibleNotes: dropsUnconvertibleNotes)
            } catch let error as Error {
                throw error
            } catch let error as TuningError {
                throw Self._workError(for: error)
            } catch {
                // Unreachable: `_convertPitchNotation` only ever throws `Work.Error` or
                // `TuningError`, both handled above.
                throw Error.unsupportedStandardConversion
            }
        }

        return Work(name: name,
                    content: newContent,
                    smpteStartTime: smpteStartTime,
                    info: info,
                    extras: extras,
                    interpretationRules: interpretationRules,
                    targetGrade: targetGrade,
                    instrumentChangeTime: instrumentChangeTime,
                    instruments: instruments,
                    defaultInstrumentID: defaultInstrumentID,
                    realizations: realizations)
    }

    // MARK: Internal Type Methods

    internal static func convertScoreTimes(in dynamicMap: DynamicMap<ScoreTime>,
                                           using timeConverter: TimeConverter) -> DynamicMap<WallTime> {
        let entries = dynamicMap.entries.map { entry in
            DynamicMap<WallTime>.StoredEntry(time: timeConverter.wallTime(at: entry.time),
                                             dynamic: entry.dynamic,
                                             extras: entry.extras)
        }

        return DynamicMap<WallTime>(entries: entries)
    }

    internal static func convertScoreTimes(in instrumentTable: InstrumentTable<ScoreTime>,
                                           using timeConverter: TimeConverter) -> InstrumentTable<WallTime> {
        let entries = instrumentTable.entries.map { entry in
            InstrumentTable<WallTime>.StoredEntry(time: timeConverter.wallTime(at: entry.time),
                                                  instrumentID: entry.instrumentID,
                                                  extras: entry.extras)
        }

        return InstrumentTable<WallTime>(entries: entries)
    }

    internal static func convertScoreTimes(in panMap: PanMap<ScoreTime>,
                                           using timeConverter: TimeConverter) -> PanMap<WallTime> {
        let entries = panMap.entries.map { entry in
            PanMap<WallTime>.StoredEntry(time: timeConverter.wallTime(at: entry.time),
                                         pan: entry.pan,
                                         extras: entry.extras)
        }

        return PanMap<WallTime>(entries: entries)
    }

    internal static func convertScoreTimes<PitchType: PitchProtocol>(in part: Part<ScoreTime, PitchType>,
                                                                     using timeConverter: TimeConverter,
                                                                     tempoMap: TempoMap) -> Part<WallTime, PitchType> {
        Part(partID: part.partID,
             name: part.name,
             strands: part.mappingStrands(noteTable: { _convertScoreTimes(in: $0, using: timeConverter, tempoMap: tempoMap) },
                                          instrumentTable: { convertScoreTimes(in: $0, using: timeConverter) },
                                          dynamicMap: { convertScoreTimes(in: $0, using: timeConverter) }),
             dynamicMap: convertScoreTimes(in: part.dynamicMap,
                                           using: timeConverter),
             instrumentTable: convertScoreTimes(in: part.instrumentTable,
                                                using: timeConverter),
             panMap: convertScoreTimes(in: part.panMap,
                                       using: timeConverter),
             pedals: part.pedals.mapValues { $0.mapTimes(timeConverter.wallTime(at:)) },
             harpPedals: part.harpPedals.mapTimes(timeConverter.wallTime(at:)),
             harpMuffles: part.harpMuffles.mapTimes(timeConverter.wallTime(at:)),
             markTable: part.markTable.convertedTimes(timeConverter.wallTime(at:)),
             interpretationRules: part.interpretationRules,
             targetGrade: part.targetGrade,
             players: part.players,
             extras: part.extras)
    }

    internal static func convertWallTimes<PitchType: PitchProtocol>(in part: Part<WallTime, PitchType>,
                                                                    using timeConverter: TimeConverter) -> Part<ScoreTime, PitchType> {
        Part(partID: part.partID,
             name: part.name,
             strands: part.mappingStrands(noteTable: { _convertWallTimes(in: $0, using: timeConverter) },
                                          instrumentTable: { _convertWallTimes(in: $0, using: timeConverter) },
                                          dynamicMap: { _convertWallTimes(in: $0, using: timeConverter) }),
             dynamicMap: _convertWallTimes(in: part.dynamicMap,
                                           using: timeConverter),
             instrumentTable: _convertWallTimes(in: part.instrumentTable,
                                                using: timeConverter),
             panMap: _convertWallTimes(in: part.panMap,
                                       using: timeConverter),
             pedals: part.pedals.mapValues { $0.mapTimes(timeConverter.scoreTime(at:)) },
             harpPedals: part.harpPedals.mapTimes(timeConverter.scoreTime(at:)),
             harpMuffles: part.harpMuffles.mapTimes(timeConverter.scoreTime(at:)),
             markTable: part.markTable.convertedTimes(timeConverter.scoreTime(at:)),
             interpretationRules: part.interpretationRules,
             targetGrade: part.targetGrade,
             players: part.players,
             extras: part.extras)
    }

    internal static func makeKeyboardToAbsolutePitchConverter(with context: ConvertContext) throws -> ([NoteNumber]) -> [Frequency?] {
        let keyboardLayout = try _keyboardLayout(of: context)

        let pitchConverter = if _isRaw(keyboardLayout) {
            try KeyboardToAbsolutePitchConverter(keyboardLayout: keyboardLayout)
        } else {
            try KeyboardToAbsolutePitchConverter(keyboardLayout: keyboardLayout,
                                                 tuningSystem: _tuningSystem(of: context),
                                                 pitchStandard: _pitchStandard(of: context))
        }

        return { pitchConverter.convert($0) }
    }

    internal static func makeStandardToAbsolutePitchConverter(with context: ConvertContext) throws -> ([Pitch]) -> [Frequency?] {
        let pitchConverter = try StandardToAbsolutePitchConverter(tuningSystem: _tuningSystem(of: context),
                                                                  pitchStandard: _pitchStandard(of: context))

        return { pitchConverter.convert($0) }
    }

    // MARK: Private Type Methods

    private static func _convertPitches<TimeType: TimeProtocol,
                                        FromPitchType: PitchProtocol,
                                        ToPitchType: PitchProtocol>(in parts: [Part<TimeType, FromPitchType>],
                                                                    using convert: ([FromPitchType], [NoteContext]) -> [ToPitchType?],
                                                                    dropsUnconvertibleNotes: Bool) throws -> [Part<TimeType, ToPitchType>] {
        //
        // The whole work goes as one sequence, so converting to standard pitch spells every part
        // alongside every other, the best general setting found (see `respell(scope:alongside:)`),
        // and each note's spelling goes back to its own strand. Other conversions go pitch by
        // pitch, so the sequence changes nothing.
        //
        let converted = convertPitches(in: parts.map { $0.strands.map(\.noteTable) },
                                       using: convert,
                                       dropsUnconvertibleNotes: dropsUnconvertibleNotes)

        return try zip(parts, converted).map { part, noteTables in
            guard let noteTables
            else { throw Error.unconvertiblePitch(partID: part.partID) }

            return _replacing(noteTablesOf: part,
                              with: noteTables)
        }
    }

    private static func _convertPitchNotation(of content: Content,
                                              to targetNotation: PitchNotation,
                                              with context: ConvertContext,
                                              dropsUnconvertibleNotes: Bool) throws -> Content {
        switch (content.cases, targetNotation) {
        case let (.absoluteScore(parts, tempoMap, meterTable, keyTable), .keyboard):
            // Absolute/Score → Keyboard/Score
            try .keyboardScore(_convertPitches(in: parts,
                                               using: _ignoringContexts(_makeAbsoluteToKeyboardPitchConverter(with: context)),
                                               dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                               tempoMap,
                               meterTable,
                               keyTable)

        case let (.absoluteScore(parts, tempoMap, meterTable, keyTable), .standard):
            // Absolute/Score → Standard/Score
            try .standardScore(_convertPitches(in: parts,
                                               using: _makeAbsoluteToStandardPitchConverter(with: context),
                                               dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                               tempoMap,
                               meterTable,
                               keyTable)

        case let (.absoluteWall(parts, keyTable), .keyboard):
            // Absolute/Wall → Keyboard/Wall
            try .keyboardWall(_convertPitches(in: parts,
                                              using: _ignoringContexts(_makeAbsoluteToKeyboardPitchConverter(with: context)),
                                              dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                              keyTable)

        case let (.absoluteWall(parts, keyTable), .standard):
            // Absolute/Wall → Standard/Wall
            try .standardWall(_convertPitches(in: parts,
                                              using: _makeAbsoluteToStandardPitchConverter(with: context),
                                              dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                              keyTable)

        case let (.keyboardScore(parts, tempoMap, meterTable, keyTable), .absolute):
            // Keyboard/Score → Absolute/Score
            try .absoluteScore(_convertPitches(in: parts,
                                               using: _ignoringContexts(makeKeyboardToAbsolutePitchConverter(with: context)),
                                               dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                               tempoMap,
                               meterTable,
                               keyTable)

        case let (.keyboardScore(parts, tempoMap, meterTable, keyTable), .standard):
            // Keyboard/Score → Standard/Score
            try .standardScore(_convertPitches(in: parts,
                                               using: _makeKeyboardToStandardPitchConverter(with: context),
                                               dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                               tempoMap,
                               meterTable,
                               keyTable)

        case let (.keyboardWall(parts, keyTable), .absolute):
            // Keyboard/Wall → Absolute/Wall
            try .absoluteWall(_convertPitches(in: parts,
                                              using: _ignoringContexts(makeKeyboardToAbsolutePitchConverter(with: context)),
                                              dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                              keyTable)

        case let (.keyboardWall(parts, keyTable), .standard):
            // Keyboard/Wall → Standard/Wall
            try .standardWall(_convertPitches(in: parts,
                                              using: _makeKeyboardToStandardPitchConverter(with: context),
                                              dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                              keyTable)

        case let (.standardScore(parts, tempoMap, meterTable, keyTable), .absolute):
            // Standard/Score → Absolute/Score
            try .absoluteScore(_convertPitches(in: parts,
                                               using: _ignoringContexts(makeStandardToAbsolutePitchConverter(with: context)),
                                               dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                               tempoMap,
                               meterTable,
                               keyTable)

        case let (.standardScore(parts, tempoMap, meterTable, keyTable), .keyboard):
            // Standard/Score → Keyboard/Score
            try .keyboardScore(_convertPitches(in: parts,
                                               using: _ignoringContexts(_makeStandardToKeyboardPitchConverter(with: context)),
                                               dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                               tempoMap,
                               meterTable,
                               keyTable)

        case let (.standardWall(parts, keyTable), .absolute):
            // Standard/Wall → Absolute/Wall
            try .absoluteWall(_convertPitches(in: parts,
                                              using: _ignoringContexts(makeStandardToAbsolutePitchConverter(with: context)),
                                              dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                              keyTable)

        case let (.standardWall(parts, keyTable), .keyboard):
            // Standard/Wall → Keyboard/Wall
            try .keyboardWall(_convertPitches(in: parts,
                                              using: _ignoringContexts(_makeStandardToKeyboardPitchConverter(with: context)),
                                              dropsUnconvertibleNotes: dropsUnconvertibleNotes),
                              keyTable)

        default:
            content
        }
    }

    private static func _convertScoreTimes<PitchType: PitchProtocol>(in noteTable: NoteTable<ScoreTime, PitchType>,
                                                                     using timeConverter: TimeConverter,
                                                                     tempoMap: TempoMap) -> NoteTable<WallTime, PitchType> {
        typealias ScoreNotes = NoteTable<ScoreTime, PitchType>

        let notes = noteTable.notes.map { note in
            let wallAttack = timeConverter.wallTime(at: note.attack)
            let wallDuration = timeConverter.wallTime(at: note.release) - wallAttack

            let ornamentation = ScoreNotes.retimed(note.ornamentation,
                                                   at: note.attack,
                                                   times: timeConverter.wallTime(at:)) {
                ScoreNotes.measuredTremoloRate($0,
                                               at: note.attack,
                                               using: tempoMap)
            }

            return NoteTable<WallTime, PitchType>.StoredNote(attack: wallAttack,
                                                             duration: wallDuration,
                                                             startPitch: note.startPitch,
                                                             endPitch: note.endPitch,
                                                             extras: note.extras,
                                                             ornamentation: ornamentation)
        }

        return NoteTable(notes: notes)
    }

    private static func _convertTimeBasis(of content: Content,
                                          to targetBasis: TimeBasis) -> Content {
        switch targetBasis {
        case .score:
            unwarpedContent(content,
                            using: TempoMap()) ?? content

        case .wall:
            warpedContent(content) ?? content
        }
    }

    private static func _convertWallTimes(in dynamicMap: DynamicMap<WallTime>,
                                          using timeConverter: TimeConverter) -> DynamicMap<ScoreTime> {
        let entries = dynamicMap.entries.map { entry in
            DynamicMap<ScoreTime>.StoredEntry(time: timeConverter.scoreTime(at: entry.time),
                                              dynamic: entry.dynamic,
                                              extras: entry.extras)
        }

        return DynamicMap<ScoreTime>(entries: entries)
    }

    private static func _convertWallTimes(in instrumentTable: InstrumentTable<WallTime>,
                                          using timeConverter: TimeConverter) -> InstrumentTable<ScoreTime> {
        let entries = instrumentTable.entries.map { entry in
            InstrumentTable<ScoreTime>.StoredEntry(time: timeConverter.scoreTime(at: entry.time),
                                                   instrumentID: entry.instrumentID,
                                                   extras: entry.extras)
        }

        return InstrumentTable<ScoreTime>(entries: entries)
    }

    private static func _convertWallTimes<PitchType: PitchProtocol>(in noteTable: NoteTable<WallTime, PitchType>,
                                                                    using timeConverter: TimeConverter) -> NoteTable<ScoreTime, PitchType> {
        typealias WallNotes = NoteTable<WallTime, PitchType>

        return NoteTable(notes: noteTable.notes.map { note in
            let scoreAttack = timeConverter.scoreTime(at: note.attack)
            let scoreDuration = timeConverter.scoreTime(at: note.release) - scoreAttack

            let ornamentation = WallNotes.retimed(note.ornamentation,
                                                  at: note.attack,
                                                  times: timeConverter.scoreTime(at:))

            return NoteTable<ScoreTime, PitchType>.StoredNote(attack: scoreAttack,
                                                              duration: scoreDuration,
                                                              startPitch: note.startPitch,
                                                              endPitch: note.endPitch,
                                                              extras: note.extras,
                                                              ornamentation: ornamentation)
        })
    }

    private static func _convertWallTimes(in panMap: PanMap<WallTime>,
                                          using timeConverter: TimeConverter) -> PanMap<ScoreTime> {
        let entries = panMap.entries.map { entry in
            PanMap<ScoreTime>.StoredEntry(time: timeConverter.scoreTime(at: entry.time),
                                          pan: entry.pan,
                                          extras: entry.extras)
        }

        return PanMap<ScoreTime>(entries: entries)
    }

    //
    // A converter that goes pitch by pitch, with no use for when each one sounds.
    //
    private static func _ignoringContexts<FromPitchType: PitchProtocol,
                                          ToPitchType: PitchProtocol>(_ convert: @escaping ([FromPitchType]) -> [ToPitchType?])
        -> ([FromPitchType], [NoteContext]) -> [ToPitchType?] {
        { pitches, _ in convert(pitches) }
    }

    private static func _isRaw(_ keyboardLayout: KeyboardLayout) -> Bool {
        switch keyboardLayout.definition {
        case .degrees,
             .pitchClasses:
            false

        case .frequencies,
             .ratios:
            true
        }
    }

    private static func _keyboardLayout(of context: ConvertContext) throws -> KeyboardLayout {
        guard let keyboardLayout = context.keyboardLayout
        else { throw Error.missingKeyboardLayout }

        return keyboardLayout
    }

    private static func _makeAbsoluteToKeyboardPitchConverter(with context: ConvertContext) throws -> ([Frequency]) -> [NoteNumber?] {
        let keyboardLayout = try _keyboardLayout(of: context)

        let pitchConverter = if _isRaw(keyboardLayout) {
            try AbsoluteToKeyboardPitchConverter(keyboardLayout: keyboardLayout,
                                                 keyMatching: context.keyMatching)
        } else {
            try AbsoluteToKeyboardPitchConverter(keyboardLayout: keyboardLayout,
                                                 tuningSystem: _tuningSystem(of: context),
                                                 pitchStandard: _pitchStandard(of: context),
                                                 keyMatching: context.keyMatching)
        }

        return { pitchConverter.convert($0) }
    }

    private static func _makeAbsoluteToStandardPitchConverter(with context: ConvertContext) throws -> ([Frequency], [NoteContext]) -> [Pitch?] {
        let keyboardLayout = try _keyboardLayout(of: context)

        let pitchConverter = if _isRaw(keyboardLayout) {
            try AbsoluteToStandardPitchConverter(keyboardLayout: keyboardLayout,
                                                 keyMatching: context.keyMatching)
        } else {
            try AbsoluteToStandardPitchConverter(keyboardLayout: keyboardLayout,
                                                 tuningSystem: _tuningSystem(of: context),
                                                 pitchStandard: _pitchStandard(of: context),
                                                 keyMatching: context.keyMatching)
        }

        return { pitchConverter.convert($0, contexts: $1) }
    }

    private static func _makeKeyboardToStandardPitchConverter(with context: ConvertContext) throws -> ([NoteNumber], [NoteContext]) -> [Pitch?] {
        let keyboardLayout = try _keyboardLayout(of: context)

        let pitchConverter = if _isRaw(keyboardLayout) {
            try KeyboardToStandardPitchConverter(keyboardLayout: keyboardLayout)
        } else {
            try KeyboardToStandardPitchConverter(keyboardLayout: keyboardLayout,
                                                 tuningSystem: _tuningSystem(of: context))
        }

        return { pitchConverter.convert($0, contexts: $1) }
    }

    private static func _makeStandardToKeyboardPitchConverter(with context: ConvertContext) throws -> ([Pitch]) -> [NoteNumber?] {
        let tuningSystem = try _tuningSystem(of: context)
        let pitchStandard = try _pitchStandard(of: context)
        let keyboardLayout = try _keyboardLayout(of: context)

        let pitchConverter = try StandardToKeyboardPitchConverter(keyboardLayout: keyboardLayout,
                                                                  tuningSystem: tuningSystem,
                                                                  pitchStandard: pitchStandard,
                                                                  keyMatching: context.keyMatching)

        return { pitchConverter.convert($0) }
    }

    private static func _pitchStandard(of context: ConvertContext) throws -> PitchStandard {
        guard let pitchStandard = context.pitchStandard
        else { throw Error.missingPitchStandard }

        return pitchStandard
    }

    private static func _replacing<TimeType: TimeProtocol,
                                   ToPitchType: PitchProtocol>(noteTablesOf part: Part<TimeType, some PitchProtocol>,
                                                               with noteTables: [NoteTable<TimeType, ToPitchType>]) -> Part<TimeType, ToPitchType> {
        let strands = zip(part.strands, noteTables).map { strand, noteTable in
            strand.replacingNoteTable(with: noteTable,
                                      instrumentTable: strand.instrumentTable,
                                      dynamicMap: strand.dynamicMap)
        }

        return Part(partID: part.partID,
                    name: part.name,
                    strands: strands,
                    dynamicMap: part.dynamicMap,
                    instrumentTable: part.instrumentTable,
                    panMap: part.panMap,
                    pedals: part.pedals,
                    harpPedals: part.harpPedals,
                    harpMuffles: part.harpMuffles,
                    markTable: part.markTable,
                    interpretationRules: part.interpretationRules,
                    targetGrade: part.targetGrade,
                    players: part.players,
                    extras: part.extras)
    }

    private static func _tuningSystem(of context: ConvertContext) throws -> any TuningSystem {
        guard let tuningSystem = context.tuningSystem
        else { throw Error.missingTuningSystem }

        return tuningSystem
    }

    private static func _workError(for error: TuningError) -> Error {
        switch error {
        case let .invalidKeyboardLayout(problem):
            .invalidKeyboardLayout(problem)

        case .unsupportedStandardConversion:
            .unsupportedStandardConversion
        }
    }
}
