// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

private import XestiNumbers
private import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Returns the keys detected from this beat-time work’s notes, as a key table, without
    /// changing the work.
    ///
    /// The music is cut into segments: one per bar of the meter table, including the pickup bar,
    /// and a whole note each where there are no bars or within a free bar longer than a whole
    /// note (counted from the bar’s start, or from time 0 before the bars). Each note counts in
    /// every segment it sounds in, for as long as it sounds there; a gliding note
    /// counts half at its start pitch and half at its end pitch. Grace and written partner
    /// pitches don’t count.
    ///
    /// The table has an entry at the start of the first segment with notes, then one at the
    /// start of each segment where the key changes. Its entries have no extras. Key numbers are
    /// read as piano keys, and frequencies as the nearest notes of a fitted 12-TET grid; see
    /// `KeyDetector`.
    ///
    /// - Parameter options:    What counts, and whether the key may change.
    ///
    /// - Returns:  The detected key table, empty if `options.scope` takes no notes.
    ///
    /// - Throws:   ``Work/Error/timeBasisMismatch(expected:)`` if this work uses wall time; an
    ///             unknown-ID case if `options.scope` names something not in this work.
    public func detectedBeatKeys(options: KeyDetectionOptions = KeyDetectionOptions()) throws(Error) -> KeyTable<BeatTime> {
        guard let body = content.body as? any BeatTimeBody
        else { throw Error.timeBasisMismatch(expected: .beat) }

        return try Self._detectedKeys(in: body,
                                      options: options,
                                      segmentStarts: Self._beatSegmentStarts(meterTable: body.meterTable))
    }

    /// Returns the keys detected from this wall-time work’s notes, as a key table, without
    /// changing the work.
    ///
    /// The music is cut into segments of `options.wallSegmentLength` each, counted from time 0.
    /// Otherwise the keys are detected as in ``detectedBeatKeys(options:)``.
    ///
    /// - Parameter options:    What counts, whether the key may change, and how long a segment
    ///                         lasts.
    ///
    /// - Returns:  The detected key table, empty if `options.scope` takes no notes.
    ///
    /// - Throws:   ``Work/Error/timeBasisMismatch(expected:)`` if this work uses beat time; an
    ///             unknown-ID case if `options.scope` names something not in this work.
    public func detectedWallKeys(options: KeyDetectionOptions = KeyDetectionOptions()) throws(Error) -> KeyTable<WallTime> {
        guard let body = content.body as? any WallTimeBody
        else { throw Error.timeBasisMismatch(expected: .wall) }

        return try Self._detectedKeys(in: body,
                                      options: options,
                                      segmentStarts: Self._wallSegmentStarts(length: options.wallSegmentLength))
    }

    /// Returns this beat-time work’s key table with only its predominant keys kept, without
    /// changing the work.
    ///
    /// Each entry is weighed against the music it governs, up to the next entry, cut into
    /// segments as in ``detectedBeatKeys(options:)`` and also at each entry. An entry is dropped
    /// when that music fits the key kept before it nearly as well. The first entry is always
    /// kept; kept entries keep their entry IDs and extras, and no entry is added or moved.
    ///
    /// - Parameter sensitivity:    How readily an entry is kept: `.fewer` keeps the fewest.
    /// - Parameter scope:          Which notes count. Defaults to ``Work/Scope/all``.
    ///
    /// - Returns:  The simplified key table. An empty table, or one with a single entry, comes
    ///             back unchanged.
    ///
    /// - Throws:   ``Work/Error/timeBasisMismatch(expected:)`` if this work uses wall time; an
    ///             unknown-ID case if `scope` names something not in this work.
    public func simplifiedBeatKeys(sensitivity: KeyDetector.Sensitivity,
                                   scope: Scope = .all) throws(Error) -> KeyTable<BeatTime> {
        guard let body = content.body as? any BeatTimeBody
        else { throw Error.timeBasisMismatch(expected: .beat) }

        return try Self._simplifiedKeys(in: body,
                                        sensitivity: sensitivity,
                                        scope: scope,
                                        segmentStarts: Self._beatSegmentStarts(meterTable: body.meterTable))
    }

    /// Returns this wall-time work’s key table with only its predominant keys kept, without
    /// changing the work.
    ///
    /// The music is cut into segments as in ``detectedWallKeys(options:)``, with
    /// `wallSegmentLength`, and also at each entry. Otherwise the table is simplified as in
    /// ``simplifiedBeatKeys(sensitivity:scope:)``.
    ///
    /// - Parameter sensitivity:        How readily an entry is kept: `.fewer` keeps the fewest.
    /// - Parameter wallSegmentLength:  How long a segment lasts. Defaults to
    ///                                 ``KeyDetectionOptions/defaultWallSegmentLength``.
    /// - Parameter scope:              Which notes count. Defaults to ``Work/Scope/all``.
    ///
    /// - Returns:  The simplified key table. An empty table, or one with a single entry, comes
    ///             back unchanged.
    ///
    /// - Throws:   ``Work/Error/timeBasisMismatch(expected:)`` if this work uses beat time; an
    ///             unknown-ID case if `scope` names something not in this work.
    public func simplifiedWallKeys(sensitivity: KeyDetector.Sensitivity,
                                   wallSegmentLength: PositiveDuration<WallDuration> = KeyDetectionOptions.defaultWallSegmentLength,
                                   scope: Scope = .all) throws(Error) -> KeyTable<WallTime> {
        guard let body = content.body as? any WallTimeBody
        else { throw Error.timeBasisMismatch(expected: .wall) }

        return try Self._simplifiedKeys(in: body,
                                        sensitivity: sensitivity,
                                        scope: scope,
                                        segmentStarts: Self._wallSegmentStarts(length: wallSegmentLength))
    }

    // MARK: Internal Type Aliases

    // The segments key detection reads, with their starts.
    internal typealias KeyDetectionSegments<PitchType: PitchProtocol> = (starts: [BeatTime], segments: [KeyDetector.Segment<PitchType>])

    // MARK: Internal Instance Methods

    // The segments `detectedBeatKeys(options:)` reads, with their starts, for an evaluation harness
    // that scores key detection against a corpus. `nil` if the pitch type isn’t `PitchType`.
    internal func keyDetectionSegments<PitchType: PitchProtocol>(scope: Scope = .all,
                                                                 as _: PitchType.Type) throws(Error) -> KeyDetectionSegments<PitchType>? {
        guard let body = content.body as? any BeatTimeBody
        else { throw Error.timeBasisMismatch(expected: .beat) }

        return try Self._keyDetectionSegments(in: body,
                                              scope: scope,
                                              segmentStarts: Self._beatSegmentStarts(meterTable: body.meterTable),
                                              as: PitchType.self)
    }

    // MARK: Private Type Aliases

    // The segments key detection reads, with their starts, in either time basis.
    private typealias Segmentation<T: TimeProtocol, P: PitchProtocol> = (starts: [T], segments: [KeyDetector.Segment<P>])

    // The starts of the segments covering a range (in whole notes or seconds), in order,
    // including any extra starts within the range.
    private typealias SegmentStarts = (_ range: Range<Number>, _ extraStarts: [Number]) -> [Number]

    // MARK: Private Type Properties

    // The length of a segment where there are no bars, and the most a free bar’s segment lasts:
    // a whole note, a bar of 4/4.
    private static let unbarredSegmentLength: Number = 1

    // MARK: Private Type Methods

    // The starts of beat-time segments: each bar's start, and every whole note within a free bar
    // longer than that; every whole note from time 0 before the bars, and from their end after
    // them.
    private static func _beatSegmentStarts(meterTable: MeterTable) -> SegmentStarts {
        { range, extraStarts in
            let length = unbarredSegmentLength
            let lowerBound = BeatTime(numberValue: range.lowerBound).require()
            let upperBound = BeatTime(numberValue: range.upperBound).require()
            let bars = meterTable.bars(overlapping: lowerBound..<upperBound)
            var starts = Set(extraStarts.filter { range.contains($0) })

            for bar in bars {
                let lower = bar.range.lowerBound.numberValue
                let upper = bar.range.upperBound.numberValue
                var start = lower

                repeat {
                    starts.insert(start)

                    start += length
                } while bar.meter.isFree && start < upper
            }

            let barredLower = bars.first?.range.lowerBound.numberValue ?? range.upperBound
            let barredUpper = bars.last?.range.upperBound.numberValue ?? range.upperBound
            var start = floor(range.lowerBound / length) * length

            while start < barredLower {
                starts.insert(start)

                start += length
            }

            start = barredUpper

            while start < range.upperBound {
                starts.insert(start)

                start += length
            }

            return starts.sorted()
        }
    }

    private static func _detectedKeys<TimeType: RenderableTime>(in body: some Body<TimeType, some PitchProtocol>,
                                                                options: KeyDetectionOptions,
                                                                segmentStarts: SegmentStarts) throws(Error) -> KeyTable<TimeType> {
        let (starts, segments) = try _segmentation(of: body,
                                                   scope: options.scope,
                                                   segmentStarts: segmentStarts)
        let keys = _keys(for: segments,
                         detector: KeyDetector(changes: options.changes))
        var table = KeyTable<TimeType>()

        guard let first = segments.firstIndex(where: { !$0.isEmpty })
        else { return table }

        for index in first..<keys.count where index == first || keys[index] != keys[index - 1] {
            _ = try? table.insert(time: starts[index],
                                  key: keys[index])
        }

        return table
    }

    // Which of `keys` to keep, whatever the spans’ pitch type.
    private static func _keptKeys<PitchType: PitchProtocol>(_ keys: [Key],
                                                            spans: [[KeyDetector.Segment<PitchType>]],
                                                            sensitivity: KeyDetector.Sensitivity) -> [Bool] {
        let detector = KeyDetector()

        switch spans {
        case let spans as [[KeyDetector.Segment<Frequency>]]:
            return detector.keptKeys(keys, spans: spans, sensitivity: sensitivity)

        case let spans as [[KeyDetector.Segment<NoteNumber>]]:
            return detector.keptKeys(keys, spans: spans, sensitivity: sensitivity)

        case let spans as [[KeyDetector.Segment<Pitch>]]:
            return detector.keptKeys(keys, spans: spans, sensitivity: sensitivity)

        default:
            preconditionFailure("Unsupported pitch type: \(PitchType.self)")
        }
    }

    private static func _keyDetectionSegments<PitchType: PitchProtocol>(in body: some BeatTimeBody,
                                                                        scope: Scope,
                                                                        segmentStarts: SegmentStarts,
                                                                        as _: PitchType.Type) throws(Error) -> KeyDetectionSegments<PitchType>? {
        let (starts, segments) = try _segmentation(of: body,
                                                   scope: scope,
                                                   segmentStarts: segmentStarts)

        guard let segments = segments as? [KeyDetector.Segment<PitchType>]
        else { return nil }

        return (starts, segments)
    }

    // The keys `detector` finds for `segments`, whatever their pitch type.
    private static func _keys<PitchType: PitchProtocol>(for segments: [KeyDetector.Segment<PitchType>],
                                                        detector: KeyDetector) -> [Key] {
        switch segments {
        case let segments as [KeyDetector.Segment<Frequency>]:
            detector.keys(for: segments)

        case let segments as [KeyDetector.Segment<NoteNumber>]:
            detector.keys(for: segments)

        case let segments as [KeyDetector.Segment<Pitch>]:
            detector.keys(for: segments)

        default:
            preconditionFailure("Unsupported pitch type: \(PitchType.self)")
        }
    }

    // The index of the first element of `values` (sorted) that satisfies `predicate`, which
    // must be false then true along it, or `values.count` if none does.
    private static func _partitionIndex(of values: [Number],
                                        where predicate: (Number) -> Bool) -> Int {
        var lower = 0
        var upper = values.count

        while lower < upper {
            let middle = (lower + upper) / 2

            if predicate(values[middle]) {
                upper = middle
            } else {
                lower = middle + 1
            }
        }

        return lower
    }

    // From the earliest attack to the latest release of `notes`, or `nil` if none sounds.
    private static func _range(of notes: [NoteTable<some RenderableTime, some PitchProtocol>.StoredNote]) -> Range<Number>? {
        let sounding = notes.filter { $0.release > $0.attack }

        guard let lower = sounding.map(\.attack.number).min(),
              let upper = sounding.map(\.release.number).max()
        else { return nil }

        return lower..<upper
    }

    // The notes `scope` takes, from every strand of every part it reaches.
    private static func _scopedNotes<WorkBody: Body>(in body: WorkBody,
                                                     scope: Scope) throws(Error) -> [NoteTable<WorkBody.TimeType, WorkBody.PitchType>.StoredNote] {
        let resolution = try scope.resolved(in: body)

        return body.parts.flatMap { part -> [NoteTable<WorkBody.TimeType, WorkBody.PitchType>.StoredNote] in
            guard let selection = resolution.selections[part.partID]
            else { return [] }

            return part.strands.flatMap { strand -> [NoteTable<WorkBody.TimeType, WorkBody.PitchType>.StoredNote] in
                let strandSelection: StrandSelection? = switch selection {
                case let .strands(strandSelections):
                    strandSelections[strand.strandID]

                case .whole:
                    .whole
                }

                switch strandSelection {
                case let .notes(noteIDs):
                    return strand.noteTable.notes.filter { noteIDs.contains($0.noteID) }

                case .whole:
                    return strand.noteTable.notes

                case nil:
                    return []
                }
            }
        }
    }

    // The segments key detection reads, cut at `segmentStarts`, with their starts; none if `scope`
    // takes no sounding notes.
    private static func _segmentation<TimeType: RenderableTime,
                                      PitchType: PitchProtocol>(of body: some Body<TimeType, PitchType>,
                                                                scope: Scope,
                                                                segmentStarts: SegmentStarts) throws(Error) -> Segmentation<TimeType, PitchType> {
        let notes = try _scopedNotes(in: body,
                                     scope: scope)

        guard let range = _range(of: notes)
        else { return ([], []) }

        let starts = segmentStarts(range, [])
        let segments = _segments(of: notes,
                                 starts: starts,
                                 end: range.upperBound)

        return (starts.map { TimeType(number: $0).require() }, segments)
    }

    // `notes` weighed into segments starting at `starts`, the last running to `end`.
    private static func _segments<PitchType: PitchProtocol>(of notes: [NoteTable<some RenderableTime, PitchType>.StoredNote],
                                                            starts: [Number],
                                                            end: Number) -> [KeyDetector.Segment<PitchType>] {
        var segments = Array(repeating: KeyDetector.Segment<PitchType>(),
                             count: starts.count)

        for note in notes {
            let attack = note.attack.number
            let release = note.release.number

            guard release > attack
            else { continue }

            // The last segment starting at or before the attack.
            var index = max(0, _partitionIndex(of: starts) { $0 > attack } - 1)

            while index < starts.count, starts[index] < release {
                let upper = index + 1 < starts.count ? starts[index + 1] : max(end, release)
                let overlap = (min(release, upper) - max(attack, starts[index])).doubleValue

                if overlap > 0 {
                    if note.startPitch == note.endPitch {
                        segments[index].add(note.startPitch, weight: overlap)
                    } else {
                        segments[index].add(note.startPitch, weight: overlap / 2)
                        segments[index].add(note.endPitch, weight: overlap / 2)
                    }
                }

                index += 1
            }
        }

        return segments
    }

    private static func _simplifiedKeys<TimeType: RenderableTime,
                                        PitchType: PitchProtocol>(in body: some Body<TimeType, PitchType>,
                                                                  sensitivity: KeyDetector.Sensitivity,
                                                                  scope: Scope,
                                                                  segmentStarts: SegmentStarts) throws(Error) -> KeyTable<TimeType> {
        let table = body.keyTable
        let entries = table.entries
        let notes = try _scopedNotes(in: body,
                                     scope: scope)

        guard entries.count > 1
        else { return table }

        let entryStarts = entries.map(\.time.number)
        var spans = Array(repeating: [KeyDetector.Segment<PitchType>](),
                          count: entries.count)

        if let range = _range(of: notes) {
            let starts = segmentStarts(range, entryStarts)
            let segments = _segments(of: notes,
                                     starts: starts,
                                     end: range.upperBound)

            for (start, segment) in zip(starts, segments) {
                // The entry governing the segment; segments before the first entry count for
                // nothing.
                guard let span = entryStarts.lastIndex(where: { $0 <= start })
                else { continue }

                spans[span].append(segment)
            }
        }

        let kept = _keptKeys(entries.map(\.key),
                             spans: spans,
                             sensitivity: sensitivity)

        return KeyTable<TimeType>(entries: zip(entries, kept).filter(\.1).map(\.0))
    }

    // The starts of wall-time segments: every `length` from time 0.
    private static func _wallSegmentStarts(length: PositiveDuration<WallDuration>) -> SegmentStarts {
        { range, extraStarts in
            let length = length.duration.numberValue
            var starts = Set(extraStarts.filter { range.contains($0) })
            var start = floor(range.lowerBound / length) * length

            while start < range.upperBound {
                starts.insert(start)

                start += length
            }

            return starts.sorted()
        }
    }
}
