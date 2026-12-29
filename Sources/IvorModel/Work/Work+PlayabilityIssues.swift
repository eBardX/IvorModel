// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

private import Foundation

extension Work {

    // MARK: Public Instance Methods

    /// Returns what in this work its instruments can’t play, or its players can’t be expected
    /// to play.
    ///
    /// The issues are worked out afresh each time, never stored, and nothing else consults them:
    /// playing and exporting go ahead whatever they find. See ``PlayabilityIssue/Kind`` for each
    /// check.
    ///
    /// The range checks hear the work as it sounds. The work is rendered (see
    /// ``rendered(options:)``), so the pitches an ornament adds are checked, and every pitch a
    /// note sounds (a glide’s start and end) is compared with the sounding ranges of the
    /// instrument in force at the note’s written attack: its strand’s instrument table if it has
    /// one, else its part’s, with a gap played by ``defaultInstrument``. Pitches and range bounds
    /// are compared as frequencies through `context`: standard pitches and bounds through its
    /// tuning system and pitch standard, keyboard pitches through its keyboard layout. A pitch is
    /// in range if it’s less than half a 12-TET semitone outside it. A note that can’t be
    /// converted, or whose instrument has no ranges or a range `context` can’t convert, isn’t
    /// checked. Each written note gives at most one range issue, the most serious, reported at what’s
    /// written: the written note, at its written attack, with the octaves that would bring it
    /// into range, if any (see ``PlayabilityIssue/octaveShift``).
    ///
    /// The pedal check compares each entry in a part’s pedal tables with the instrument in force
    /// at its time in the part’s own instrument table (pedals belong to the part, not a strand),
    /// with a gap played by ``defaultInstrument``. Entries for a pedal the instrument lacks give
    /// one notice for each run of them under one instrument, at the run’s first entry; an entry
    /// on an instrument with the pedal ends the run.
    ///
    /// The polyphony check counts the different pitches sounding at each attack in a part, across
    /// its strands, as written, so ornaments don’t count. More than the instrument’s
    /// `Instrument.Profile.maximumPolyphony` times the part’s ``Part/players`` give one warning,
    /// at the first note attacked there. Notes on different instruments are counted apart, and a
    /// section, or an instrument with no limit, isn’t checked. An earlier note that ends within
    /// 0.1 seconds of the attack doesn’t count, nor does any earlier note on a pedal harp, whose
    /// strings sound on without the fingers; and the notes of a marked roll, played one after
    /// another, count as no more than the limit. So do the notes of an unmarked chord of up to
    /// four on a bowed string, which its player breaks across the strings.
    ///
    /// The change time check looks for a part’s player having to change instruments too fast. Where
    /// the instrument changes from one note to the next, the time from the last release before to
    /// the first attack after is compared with the new instrument’s
    /// `Instrument.Profile.changeTime`, else the work’s ``instrumentChangeTime``. Too short gives a
    /// warning at the first note after. A strand with its own instrument table is checked apart.
    /// Going between two definitions made from the same library or catalog instrument, such as a
    /// violin and a muted violin, isn’t a change; nor is going to or from one without a family,
    /// or to a voice.
    ///
    /// - Parameter context:    The dependencies for comparing pitches as frequencies. Defaults
    ///                         to ``ConvertContext/default``.
    ///
    /// - Returns:  The issues in part order, then in written time order, errors before warnings
    ///             before notices at one time.
    ///
    /// - Throws:   A ``Work/Error`` if the work can’t be rendered.
    public func playabilityIssues(context: ConvertContext = .default) throws(Error) -> [PlayabilityIssue] {
        try _playabilityIssues(in: content.body,
                               context: context)
    }

    /// Returns a Boolean value indicating whether a part plays a pedal harp: whether any
    /// instrument definition it plays, in its own instrument table or a strand’s, gaps included
    /// (as the `instrumentIDs(playedBy:)` method for a part counts them), is one.
    ///
    /// - Parameter partID: The ID of the part.
    ///
    /// - Returns:  `true` if the part plays a pedal harp; `false` if it doesn’t, or no part has
    ///             `partID`.
    public func playsPedalHarp(_ partID: PartID) -> Bool {
        func plays(in body: some Body) -> Bool {
            guard let part = body.parts.first(where: { $0.partID == partID })
            else { return false }

            return _playsPedalHarp(part)
        }

        return plays(in: content.body)
    }

    // MARK: Private Type Aliases

    //
    // What's wrong with one sounding pitch: the issue's kind and side.
    //
    private typealias RangeFinding = (kind: PlayabilityIssue.Kind, side: PlayabilityIssue.Side)

    //
    // An issue with the written time it sorts by.
    //
    private typealias TimedIssue<TimeType: TimeProtocol> = (time: TimeType, issue: PlayabilityIssue)

    // MARK: Private Type Properties

    //
    // The most octaves a range issue's suggestion may move its note.
    //
    private static let maximumOctaveShift = 3

    // MARK: Private Type Methods

    //
    // What's wrong with a pitch of `hertz` against `bands`: outside the possible range, else
    // outside `targetGrade`'s; `nil` if it's in range.
    //
    private static func _finding(for hertz: Double,
                                 in bands: RangeChecker.Bands,
                                 targetGrade: Instrument.TargetGrade) -> RangeFinding? {
        if let side = bands.side(of: hertz, for: .possible) {
            return (.outsidePossibleRange, side)
        }

        if let side = bands.side(of: hertz, for: targetGrade.grade) {
            return (.outsideTargetRange(targetGrade), side)
        }

        return nil
    }

    //
    // How each kind of pitch converts to a frequency through `context`, or `nil` if it can't.
    //
    private static func _frequencyConverter<PitchType: PitchProtocol>(for type: PitchType.Type,
                                                                      context: ConvertContext) -> ((PitchType) -> Frequency?)? {
        if PitchType.self == Frequency.self {
            return { $0 as? Frequency }
        }

        if PitchType.self == NoteNumber.self {
            guard let convert = try? makeKeyboardToAbsolutePitchConverter(with: context)
            else { return nil }

            return { pitch in (pitch as? NoteNumber).flatMap { convert([$0])[0] } }
        }

        guard let convert = try? makeStandardToAbsolutePitchConverter(with: context)
        else { return nil }

        return { pitch in (pitch as? Pitch).flatMap { convert([$0])[0] } }
    }

    //
    // The fewest octaves, toward the range, that bring every one of `pitches` into the range
    // `finding` misses: within `maximumOctaveShift`, and only where each move sounds a pure
    // octave.  `nil` if there's none.
    //
    private static func _octaveShift<PitchType: PitchProtocol>(for pitches: [PitchType],
                                                               finding: RangeFinding,
                                                               bands: RangeChecker.Bands,
                                                               frequency: (PitchType) -> Frequency?,
                                                               move: (PitchType, Int) -> PitchType?) -> Int? {
        let grade: Instrument.Grade = switch finding.kind {
        case let .outsideTargetRange(targetGrade):
            targetGrade.grade

        default:
            .possible
        }

        let step = finding.side == .below ? 1 : -1
        let hertz = pitches.map { frequency($0)?.doubleValue }

        for count in 1...maximumOctaveShift {
            let octaves = step * count
            var fits = true

            for (pitch, original) in zip(pitches, hertz) {
                guard let original,
                      let moved = move(pitch, octaves),
                      let movedHertz = frequency(moved)?.doubleValue
                else { return nil }

                //
                // A move that isn't a pure octave (a keyboard layout whose period isn't one)
                // suggests nothing.
                //
                guard abs(log2(movedHertz / original) - Double(octaves)) < 1.0 / 1_200
                else { return nil }

                if bands.side(of: movedHertz, for: grade) != nil {
                    fits = false
                }
            }

            if fits {
                return octaves
            }
        }

        return nil
    }

    //
    // `issues` in time order, more serious first at one time, otherwise as they came.
    //
    private static func _sorted(_ issues: [TimedIssue<some TimeProtocol>]) -> [PlayabilityIssue] {
        issues.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.time != rhs.element.time {
                    return lhs.element.time < rhs.element.time
                }

                if lhs.element.issue.severity != rhs.element.issue.severity {
                    return lhs.element.issue.severity > rhs.element.issue.severity
                }

                return lhs.offset < rhs.offset
            }
            .map(\.element.issue)
    }

    // MARK: Private Instance Methods

    //
    // The notice for a part with harp pedal or muffle entries that never plays a pedal harp, at
    // its first entry, or `nil`.
    //
    private func _harpNotice<TimeType: TimeProtocol>(for part: Part<TimeType, some PitchProtocol>) -> TimedIssue<TimeType>? {
        let firstTimes = [part.harpPedals.timeRange?.lowerBound,
                          part.harpMuffles.timeRange?.lowerBound].compactMap(\.self)

        guard let first = firstTimes.min(),
              !_playsPedalHarp(part),
              let time = WorkTime(first)
        else { return nil }

        return (first, PlayabilityIssue(kind: .harpDataWithoutPedalHarp,
                                        partID: part.partID,
                                        time: time))
    }

    //
    // The notices for a part's pedal entries on instruments without that pedal: one for each
    // run of them under one instrument, at its first entry.
    //
    private func _pedalNotices<TimeType: TimeProtocol>(for part: Part<TimeType, some PitchProtocol>) -> [TimedIssue<TimeType>] {
        var notices: [TimedIssue<TimeType>] = []

        for pedal in Pedal.allCases {
            guard let table = part.pedals[pedal]
            else { continue }

            var runInstrumentID: InstrumentID?

            for entry in table {
                let instrumentID = instrumentID(in: part,
                                                at: entry.time)
                let hasPedal = (instruments[instrumentID] ?? .vanilla).profile.pedals.contains(pedal)

                guard !hasPedal
                else {
                    runInstrumentID = nil
                    continue
                }

                guard runInstrumentID != instrumentID,
                      let time = WorkTime(entry.time)
                else { continue }

                runInstrumentID = instrumentID

                notices.append((entry.time, PlayabilityIssue(kind: .pedalNotOnInstrument(pedal),
                                                             partID: part.partID,
                                                             time: time,
                                                             instrumentID: instrumentID)))
            }
        }

        return notices
    }

    private func _playabilityIssues<Body: Work.Body>(in body: Body,
                                                     context: ConvertContext) throws(Error) -> [PlayabilityIssue] {
        let rangeIssues = try _rangeIssues(in: body.parts,
                                           context: context) ?? [:]

        let seconds = _secondsConverter(for: Body.TimeType.self)

        return body.parts.flatMap { part in
            var issues = rangeIssues[part.partID] ?? []

            issues.append(contentsOf: polyphonyIssues(in: part,
                                                      seconds: seconds))

            issues.append(contentsOf: changeTimeIssues(in: part,
                                                       seconds: seconds))

            issues.append(contentsOf: _pedalNotices(for: part))

            if let notice = _harpNotice(for: part) {
                issues.append(notice)
            }

            return Self._sorted(issues)
        }
    }

    private func _playsPedalHarp(_ part: Part<some TimeProtocol, some PitchProtocol>) -> Bool {
        instrumentIDs(playedBy: part).contains { instruments[$0]?.profile.isPedalHarp == true }
    }

    private func _rangeIssues<TimeType: TimeProtocol,
                              PitchType: PitchProtocol>(in part: Part<TimeType, PitchType>,
                                                        notes: [TracedNote<TimeType, PitchType>],
                                                        bands: [InstrumentID: RangeChecker.Bands],
                                                        frequency: (PitchType) -> Frequency?,
                                                        move: (PitchType, Int) -> PitchType?) -> [TimedIssue<TimeType>] {
        typealias Written = (note: NoteTable<TimeType, PitchType>.Note, strand: Strand<TimeType, PitchType>)
        var written: [NoteID: Written] = [:]

        for strand in part.strands {
            for note in strand.noteTable {
                written[note.noteID] = (note, strand)
            }
        }

        let grade = part.targetGrade ?? targetGrade
        var findings: [NoteID: RangeFinding] = [:]
        var order: [NoteID] = []
        var sounding: [NoteID: (pitches: [PitchType], bands: RangeChecker.Bands)] = [:]

        for traced in notes {
            guard let source = written[traced.sourceNoteID]
            else { continue }

            let instrumentID = instrumentID(in: part,
                                            strand: source.strand,
                                            at: source.note.attack)

            guard let instrumentBands = bands[instrumentID]
            else { continue }

            sounding[traced.sourceNoteID, default: ([], instrumentBands)].pitches += [traced.note.startPitch, traced.note.endPitch]

            for pitch in [traced.note.startPitch, traced.note.endPitch] {
                guard let hertz = frequency(pitch)?.doubleValue,
                      let finding = Self._finding(for: hertz,
                                                  in: instrumentBands,
                                                  targetGrade: grade)
                else { continue }

                if let existing = findings[traced.sourceNoteID] {
                    if finding.kind.severity > existing.kind.severity {
                        findings[traced.sourceNoteID] = finding
                    }
                } else {
                    findings[traced.sourceNoteID] = finding
                    order.append(traced.sourceNoteID)
                }
            }
        }

        return order.compactMap { noteID in
            guard let finding = findings[noteID],
                  let source = written[noteID],
                  let time = WorkTime(source.note.attack)
            else { return nil }

            return (source.note.attack,
                    PlayabilityIssue(kind: finding.kind,
                                     partID: part.partID,
                                     time: time,
                                     strandID: source.strand.strandID,
                                     noteID: noteID,
                                     instrumentID: instrumentID(in: part,
                                                                strand: source.strand,
                                                                at: source.note.attack),
                                     side: finding.side,
                                     octaveShift: sounding[noteID].flatMap {
                                         Self._octaveShift(for: $0.pitches,
                                                           finding: finding,
                                                           bands: $0.bands,
                                                           frequency: frequency,
                                                           move: move)
                                     }))
        }
    }

    //
    // The range issues of each part, with each one's written time; `nil` if nothing can be checked (no conversion, or no instrument with ranges),
    // so the work isn't rendered for nothing.
    //
    private func _rangeIssues<TimeType: TimeProtocol,
                              PitchType: PitchProtocol>(in parts: [Part<TimeType, PitchType>],
                                                        context: ConvertContext) throws(Error) -> [PartID: [TimedIssue<TimeType>]]? {
        guard let checker = RangeChecker(context: context),
              let frequency = Self._frequencyConverter(for: PitchType.self,
                                                       context: context)
        else { return nil }

        let move = Self.octaveMover(for: PitchType.self,
                                    context: context) ?? { _, _ in nil }

        var bandsByInstrument: [InstrumentID: RangeChecker.Bands] = [:]

        for (instrumentID, instrument) in instruments {
            bandsByInstrument[instrumentID] = checker.bands(of: instrument.profile)
        }

        guard !bandsByInstrument.isEmpty
        else { return nil }

        let traced = try tracedRendering()
        var result: [PartID: [TimedIssue<TimeType>]] = [:]

        for part in parts {
            guard let notes = traced.tracedNotes(partID: part.partID,
                                                 as: Part<TimeType, PitchType>.self)
            else { continue }

            result[part.partID] = _rangeIssues(in: part,
                                               notes: notes,
                                               bands: bandsByInstrument,
                                               frequency: frequency,
                                               move: move)
        }

        return result
    }

    //
    // How this work's times are measured in seconds: through its tempo map, if they're score
    // times.
    //
    private func _secondsConverter<TimeType: TimeProtocol>(for type: TimeType.Type) -> (TimeType) -> Number {
        let converter = TimeConverter(tempoMap: tempoMap ?? TempoMap())

        return { time in
            if let scoreTime = time as? ScoreTime {
                return converter.wallTime(at: scoreTime).numberValue
            }

            return (time as? WallTime)?.numberValue ?? 0
        }
    }
}
