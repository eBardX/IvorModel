// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

private import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Returns a new work with wall-time content converted to score time using the given tempo
    /// map — re-deriving editable score-time content from a wall-time recording, e.g. a tapped-in
    /// or detected tempo map. `nil` for score-time content, which is already score time. The new
    /// work keeps this work’s ``Work/smpteStartTime``, ``Work/info``, ``Work/extras``,
    /// ``Work/interpretationRules``, ``Work/targetGrade``, ``Work/instrumentChangeTime``,
    /// ``Work/instruments``, ``Work/defaultInstrumentID`` and ``Work/realizations``, and its parts
    /// keep their IDs, extras, interpretation rules, target grades and players. Marks and
    /// ornamentation convert with the notes, each written length at the tempo where it starts.
    ///
    /// Unlike
    /// ``Work/convert(timeBasis:pitchNotation:context:dropsUnconvertibleNotes:appliesFermataHolds:)``’s
    /// own wall-to-score conversion, which always produces content backed by a fresh, empty tempo
    /// map, the score-time content this method returns carries `tempoMap` itself forward as its own
    /// tempo map — the point of this method is to hand back editable score-time content that stays
    /// coherent with the very tempo curve used to derive its score positions. Its key table
    /// converts with the notes, and its meter table starts out empty.
    ///
    /// Always succeeds, even on a locked work — see ``warped(appliesFermataHolds:)``’s doc comment
    /// for why.
    ///
    /// - Parameter tempoMap:   The tempo map to convert wall times to score times with.
    ///
    /// - Returns:  The converted work, or `nil` for score-time content.
    public func unwarped(using tempoMap: TempoMap) -> Work? {
        guard let newContent = Self.unwarpedContent(content,
                                                    using: tempoMap)
        else { return nil }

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

    /// Returns a new work with score-time, absolute-pitch content converted to wall time, using
    /// this work’s own tempo map, with note pitches varispeed-shifted to reflect the tempo in
    /// effect at each note’s attack and release. `nil` for any content other than `.absoluteScore`
    /// — no other pitch notation has an exact representation for a continuous pitch shift (see
    /// ``NoteTable/varispeeded(using:normalTempo:)``). The new work keeps this work’s
    /// ``Work/smpteStartTime``, ``Work/info``, ``Work/extras``, ``Work/interpretationRules``,
    /// ``Work/targetGrade``, ``Work/instrumentChangeTime``, ``Work/instruments``,
    /// ``Work/defaultInstrumentID`` and ``Work/realizations``, and its parts keep their IDs,
    /// extras, interpretation rules, target grades and players. Part marks and ornamentation
    /// convert with the notes, and grace pitches shift like the note’s own: a figure before it by
    /// the tempo at the attack, a figure after it by the tempo at the release.
    ///
    /// The parameter maps (`dynamicMap`, `panMap`), the instrument table and the key table go
    /// through the same plain time conversion ``warped(appliesFermataHolds:)`` uses; only note
    /// pitches are varispeed-shifted. Like harp pedals, keys aren’t shifted, so away from
    /// `normalTempo` they describe the music as written rather than as it sounds.
    ///
    /// Works even on a locked work — see ``warped(appliesFermataHolds:)``’s doc comment for why.
    ///
    /// - Parameter normalTempo:    The reference tempo used for pitch shifting. Defaults to
    ///                             `.default`.
    ///
    /// - Returns:  The converted work, or `nil` for any content other than `.absoluteScore`.
    ///
    /// - Throws:   ``Work/Error/transformFailure(kind:partID:detail:)`` with kind
    ///             ``Work/TransformKind/varispeed`` if shifting any note’s pitch by the tempo
    ///             ratio in effect produces a frequency outside the representable range.
    public func varispeeded(normalTempo: Tempo = .default) throws(Error) -> Work? {
        guard case let .absoluteScore(parts, tempoMap, _, keyTable) = content.cases
        else { return nil }

        let timeConverter = TimeConverter(tempoMap: tempoMap)
        var newParts: [Part<WallTime, Frequency>] = []

        for part in parts {
            let strands = try part.mappingStrands(noteTable: { noteTable throws(Error) in
                do throws(NoteTable<ScoreTime, Frequency>.Error) {
                    return try noteTable.varispeeded(using: tempoMap,
                                                     normalTempo: normalTempo)
                } catch {
                    throw .transformFailure(kind: .varispeed,
                                            partID: part.partID,
                                            detail: error.message)
                }
            },
                                                  instrumentTable: { Self.convertScoreTimes(in: $0, using: timeConverter) },
                                                  dynamicMap: { Self.convertScoreTimes(in: $0, using: timeConverter) })

            newParts.append(Part(partID: part.partID,
                                 name: part.name,
                                 strands: strands,
                                 dynamicMap: Self.convertScoreTimes(in: part.dynamicMap,
                                                                    using: timeConverter),
                                 instrumentTable: Self.convertScoreTimes(in: part.instrumentTable,
                                                                         using: timeConverter),
                                 panMap: Self.convertScoreTimes(in: part.panMap,
                                                                using: timeConverter),
                                 pedals: part.pedals.mapValues { $0.mapTimes(timeConverter.wallTime(at:)) },
                                 harpPedals: part.harpPedals.mapTimes(timeConverter.wallTime(at:)),
                                 harpMuffles: part.harpMuffles.mapTimes(timeConverter.wallTime(at:)),
                                 markTable: part.markTable.convertedTimes(timeConverter.wallTime(at:)),
                                 interpretationRules: part.interpretationRules,
                                 targetGrade: part.targetGrade,
                                 players: part.players,
                                 extras: part.extras))
        }

        return Work(name: name,
                    content: .absoluteWall(newParts,
                                           keyTable.mapTimes(timeConverter.wallTime(at:))),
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

    /// Returns a new work with score-time content converted to wall time, using this work’s own
    /// tempo map — a fixed-media export at the tempo curve currently in effect. `nil` for
    /// wall-time content, which has no tempo map to convert with. The new work keeps this
    /// work’s ``Work/smpteStartTime``, ``Work/info``, ``Work/extras``,
    /// ``Work/interpretationRules``, ``Work/targetGrade``, ``Work/instrumentChangeTime``,
    /// ``Work/instruments``, ``Work/defaultInstrumentID`` and ``Work/realizations``, and its parts
    /// keep their IDs, extras, interpretation rules, target grades and players. The key table
    /// converts with the notes; the meter table is dropped, since wall time has no bars. Marks and
    /// ornamentation convert with the notes, each written length at the tempo where it starts, and
    /// a measured tremolo gains a rate in notes per second, so it keeps its speed.
    ///
    /// Always succeeds, even on a locked work: this returns an independent, unlocked copy rather
    /// than mutating `self`, so ``Work/isLocked`` — which only protects `self` from being
    /// modified — does not apply here.
    ///
    /// Fermatas and caesuras are kept as signs by default. With `appliesFermataHolds`, their holds
    /// and pauses first slow the tempo, as ``RenderingOptions/FermataMode/tempoChanges`` does,
    /// and are then removed (see ``rendered(options:)``).
    ///
    /// - Parameter appliesFermataHolds:    Whether to turn fermata holds and caesura pauses into
    ///                                     time and remove their signs. Defaults to `false`.
    ///
    /// - Returns:  The converted work, or `nil` for wall-time content.
    public func warped(appliesFermataHolds: Bool = false) -> Work? {
        let source = appliesFermataHolds ? applyingTimeline(mode: .tempoChanges).work : self

        guard let newContent = Self.warpedContent(source.content)
        else { return nil }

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

    //
    // `content` converted to score time with `tempoMap`, or `nil` if it's already in score time.
    // `convert(timeBasis:pitchNotation:context:dropsUnconvertibleNotes:appliesFermataHolds:)` uses
    // it too, with a fresh, empty tempo map.
    //
    internal static func unwarpedContent(_ content: Content,
                                         using tempoMap: TempoMap) -> Content? {
        guard let body = content.body as? any WallTimeBody
        else { return nil }

        return Content(body: _unwarpedBody(body,
                                           using: tempoMap))
    }

    //
    // `content` converted to wall time with its own tempo map, or `nil` if it's already in wall
    // time. `convert(timeBasis:pitchNotation:context:dropsUnconvertibleNotes:appliesFermataHolds:)`
    // uses it too.
    //
    internal static func warpedContent(_ content: Content) -> Content? {
        guard let body = content.body as? any ScoreTimeBody
        else { return nil }

        return Content(body: _warpedBody(body))
    }

    // MARK: Private Type Methods

    //
    // A score-time body with `body`'s parts and key table converted to score time with `tempoMap`,
    // which becomes its tempo map; its meter table starts out empty.
    //
    private static func _unwarpedBody(_ body: some WallTimeBody,
                                      using tempoMap: TempoMap) -> any Work.Body {
        let timeConverter = TimeConverter(tempoMap: tempoMap)

        let parts = body.parts.map { part in
            convertWallTimes(in: part,
                             using: timeConverter)
        }

        return Work.ScoreBody(parts: parts,
                              tempoMap: tempoMap,
                              keyTable: body.keyTable.mapTimes(timeConverter.scoreTime(at:)))
    }

    //
    // A wall-time body with `body`'s parts and key table, converted to wall time with its own
    // tempo map.
    //
    private static func _warpedBody(_ body: some ScoreTimeBody) -> any Work.Body {
        let timeConverter = TimeConverter(tempoMap: body.tempoMap)

        let parts = body.parts.map { part in
            convertScoreTimes(in: part,
                              using: timeConverter,
                              tempoMap: body.tempoMap)
        }

        return Work.WallBody(parts: parts,
                             keyTable: body.keyTable.mapTimes(timeConverter.wallTime(at:)))
    }
}
