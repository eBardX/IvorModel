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
    /// timing checks measure seconds after fermata holds, through the tempo map in a beat work.
    /// Each issue is reported at what’s written: the written note, the entry, the written time.
    ///
    /// - Parameter partID: The ID of the harp part.
    /// - Parameter rules:  The thresholds to check against. Defaults to the default rules.
    ///
    /// - Returns:  The issues in written time order, errors before warnings at one time.
    ///
    /// - Throws:   ``Work/Error/pitchNotationMismatch(expected:)`` if this work isn’t in standard
    ///             pitch notation; ``Work/Error/unknownPartID(_:)`` if no part has the ID;
    ///             otherwise, a ``Work/Error`` if the work can’t be rendered.
    public func harpPedalIssues(partID: PartID,
                                rules: HarpPedalRules = HarpPedalRules()) throws(Error) -> [HarpPedalIssue] {
        switch content.cases {
        case let .standardBeat(parts, _, _, _):
            return try _harpPedalIssues(part: Self.harpPart(partID, in: parts),
                                        rules: rules,
                                        workTime: WorkTime.beat) { rendered in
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
    // clock: its times in seconds.
    //
    private func _harpPedalIssues<TimeType: RenderableTime>(part: Part<TimeType, Pitch>,
                                                            rules: HarpPedalRules,
                                                            workTime: @escaping (TimeType) -> WorkTime,
                                                            seconds: (Work) -> (TimeType) -> Number) throws(Error) -> [HarpPedalIssue] {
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
                                workTime: workTime).issues()
    }
}
