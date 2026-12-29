// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Public Instance Methods

    /// Returns what in a harp part its pedal settings can’t play, or can play only with
    /// difficulty.
    ///
    /// The issues are worked out afresh each time, never stored, and nothing else consults
    /// them: playing and exporting go ahead whatever they find. A part with no harp pedal
    /// entries isn’t a harp part, and has none. See ``HarpPedalIssue/Kind`` for each check.
    ///
    /// The checks hear the work as it sounds: the part is rendered (see
    /// ``rendered(options:)``), so an ornament’s pitches are checked when they play, and the
    /// timing checks measure seconds after fermata holds, through the tempo map in a score-time
    /// work. Each issue is reported at what’s written: the written note, the entry, the written
    /// time.
    ///
    /// - Parameter partID: The ID of the harp part.
    /// - Parameter rules:  The thresholds to check against, or `nil` for the part’s own (see
    ///                     ``harpPedalRules(partID:)``). Defaults to `nil`.
    ///
    /// - Returns:  The issues in written time order, errors before warnings at one time.
    ///
    /// - Throws:   ``Work/Error/pitchNotationMismatch(expected:)`` if this work isn’t in standard
    ///             pitch notation; ``Work/Error/unknownPartID(_:)`` if no part has the ID;
    ///             otherwise, a ``Work/Error`` if the work can’t be rendered.
    public func harpPedalIssues(partID: PartID,
                                rules: HarpPedalRules? = nil) throws(Error) -> [HarpPedalIssue] {
        let rules = rules ?? harpPedalRules(partID: partID)

        switch content.cases {
        case let .standardScore(parts, _, _, _):
            return try _harpPedalIssues(part: Self.harpPart(partID, in: parts),
                                        rules: rules,
                                        workTime: WorkTime.score) { rendered in
                let converter = TimeConverter(tempoMap: rendered.tempoMap ?? TempoMap())

                return { converter.wallTime(at: $0).numberValue }
            }

        case let .standardWall(parts, _):
            return try _harpPedalIssues(part: Self.harpPart(partID, in: parts),
                                        rules: rules,
                                        workTime: WorkTime.wall) { _ in
                { $0.numberValue }
            }

        default:
            throw .pitchNotationMismatch(expected: .standard)
        }
    }

    /// Returns the thresholds a harp part’s pedaling is checked against and pedaled by, when
    /// none are given: those of the first pedal harp the part plays that carries its own (see
    /// `Instrument.Profile.harpPedalRules`), in the order the `instrumentIDs(playedBy:)` method
    /// for a part gives them, or else the defaults.
    ///
    /// - Parameter partID: The ID of the harp part.
    ///
    /// - Returns:  The part’s rules; the defaults if no part has `partID`.
    public func harpPedalRules(partID: PartID) -> HarpPedalRules {
        func rules(in body: some Body) -> HarpPedalRules? {
            guard let part = body.parts.first(where: { $0.partID == partID })
            else { return nil }

            return instrumentIDs(playedBy: part).lazy.compactMap { instrumentID in
                self.instruments[instrumentID].flatMap { $0.profile.isPedalHarp ? $0.profile.harpPedalRules : nil }
            }.first
        }

        return rules(in: content.body) ?? HarpPedalRules()
    }

    // MARK: Internal Type Methods

    //
    // The part with `partID` among `parts`, for the harp pedal checks and the pedaler.
    //
    internal static func harpPart<TimeType: TimeProtocol>(_ partID: PartID,
                                                          in parts: [Part<TimeType, Pitch>]) throws(Error) -> Part<TimeType, Pitch> {
        guard let part = parts.first(where: { $0.partID == partID })
        else { throw .unknownPartID(partID) }

        return part
    }

    // MARK: Private Instance Methods

    //
    // The issues of `part`, written, from this work rendered. `seconds` makes the rendered work's
    // clock: its times in seconds. Where an uncovered note's fix belongs is found only when some
    // note is uncovered (see `harpPedalProbe(_:extraTimes:seconds:)`).
    //
    private func _harpPedalIssues<TimeType: RenderableTime>(part: Part<TimeType, Pitch>,
                                                            rules: HarpPedalRules,
                                                            workTime: @escaping (TimeType) -> WorkTime,
                                                            seconds: @escaping (Work) -> (TimeType) -> Number) throws(Error) -> [HarpPedalIssue] {
        guard !part.harpPedals.isEmpty
        else { return [] }

        let traced = try tracedRendering()

        guard let rendered = traced.rendering.work.part(part.partID, as: Part<TimeType, Pitch>.self),
              let notes = traced.tracedNotes(partID: part.partID, as: Part<TimeType, Pitch>.self)
        else { return [] }

        return HarpPedalChecker(written: part,
                                notes: notes,
                                table: rendered.harpPedals,
                                muffles: rendered.harpMuffles,
                                rules: rules,
                                seconds: seconds(traced.rendering.work),
                                workTime: workTime) { [self] in
            let extraTimes = part.harpPedals.map(\.time)

            return (try? harpPedalProbe(part, extraTimes: extraTimes, seconds: seconds).candidates) ?? []
        }.issues()
    }
}
