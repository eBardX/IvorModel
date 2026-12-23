// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Returns the tables of another score-time work that would change this one, if copied for the
    /// time some of its notes span.
    ///
    /// - Parameter noteIDs:    The IDs of the notes that give the span, wherever they are in
    ///                         `source`.
    /// - Parameter source:     The work the notes are in.
    /// - Parameter offset:     How far from the notes in `source` their copies are.
    ///
    /// - Returns:  The tables that
    ///             ``copyTables(_:spanning:from:movedBy:)-(_,_,_,DirectedDuration<ScoreDuration>)``
    ///             would change anything with, which is none if it would throw an error.
    public func copyableTables(spanning noteIDs: Set<NoteID>,
                               from source: Work,
                               movedBy offset: DirectedDuration<ScoreDuration>) -> Set<CopiedTable> {
        _copyableTables { (work: inout Work, table) throws(Error) in
            try work.copyTables([table],
                                spanning: noteIDs,
                                from: source,
                                movedBy: offset)
        }
    }

    /// Returns the tables of another wall-time work that would change this one, if copied for the
    /// time some of its notes span.
    ///
    /// - Parameter noteIDs:    The IDs of the notes that give the span, wherever they are in
    ///                         `source`.
    /// - Parameter source:     The work the notes are in.
    /// - Parameter offset:     How far from the notes in `source` their copies are.
    ///
    /// - Returns:  The tables that
    ///             ``copyTables(_:spanning:from:movedBy:)-(_,_,_,DirectedDuration<WallDuration>)``
    ///             would change anything with, which is none if it would throw an error.
    public func copyableTables(spanning noteIDs: Set<NoteID>,
                               from source: Work,
                               movedBy offset: DirectedDuration<WallDuration>) -> Set<CopiedTable> {
        _copyableTables { (work: inout Work, table) throws(Error) in
            try work.copyTables([table],
                                spanning: noteIDs,
                                from: source,
                                movedBy: offset)
        }
    }

    /// Copies tables of another score-time work to this one, for the time some of its notes span.
    ///
    /// The span runs from the earliest attack to the latest release of the notes, moved by
    /// `offset`: where copies of them land when moved as far. Each table named takes the place of
    /// this work’s own within it, and changes every part there. No note moves. After the span,
    /// this work’s own tempo, meter and key resume, as long as it has them.
    ///
    /// - **Tempo:** the speed steps at each end of the span, so that no ramp crosses it; see
    ///   `TempoMap.replaceEntries(within:with:from:)`. The JohnnySonic ramp extras of a ramp cut
    ///   short are dropped.
    /// - **Meter:** an entry always begins a bar, so the new bars begin at the first barline
    ///   `source` has in the span, or with a pickup, if the span starts at time 0. They run on to
    ///   this work’s next barline after the span, so every barline from there on stays where it
    ///   was. A free meter begins and ends right at the span’s ends.
    /// - **Key:** the key in effect at the span’s start comes along too.
    ///
    /// Entries copied keep their extras, and get new identities. A table with nothing in the span
    /// to bring changes nothing; see
    /// ``copyableTables(spanning:from:movedBy:)-(_,_,DirectedDuration<ScoreDuration>)``. The works’
    /// pitch notations may differ.
    ///
    /// - Parameter tables:     The tables to copy.
    /// - Parameter noteIDs:    The IDs of the notes that give the span, wherever they are in
    ///                         `source`. If there are none, nothing changes.
    /// - Parameter source:     The work the notes are in: another work, this one, or an earlier
    ///                         state of this one.
    /// - Parameter offset:     How far from the notes in `source` their copies are.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if this work or `source` does not
    ///             use score time;
    ///             ``Work/Error/unknownNoteID(_:)`` if a note isn’t in `source`; otherwise, a
    ///             transform-failure case naming the part of `source` with the earliest note, if
    ///             `offset` would move it before time 0.
    public mutating func copyTables(_ tables: Set<CopiedTable>,
                                    spanning noteIDs: Set<NoteID>,
                                    from source: Work,
                                    movedBy offset: DirectedDuration<ScoreDuration>) throws(Error) {
        try ensureUnlocked()

        guard var body = content.body as? any ScoreTimeBody,
              let sourceBody = source.content.body as? any ScoreTimeBody
        else { throw .timeBasisMismatch(expected: .score) }

        try Self._copyTables(tables,
                             spanning: noteIDs,
                             from: sourceBody,
                             to: &body,
                             movedBy: offset)

        content.body = body
    }

    /// Copies tables of another wall-time work to this one, for the time some of its notes span.
    ///
    /// The span runs from the earliest attack to the latest release of the notes, moved by
    /// `offset`: where copies of them land when moved as far. The keys `source` has there,
    /// including the one in effect at the span’s start, take the place of this work’s own within
    /// it, for every part. After the span, this work’s own key resumes, if it has one.
    ///
    /// Entries copied keep their extras, and get new identities. If `source` has no key in the
    /// span, nothing changes; see
    /// ``copyableTables(spanning:from:movedBy:)-(_,_,DirectedDuration<WallDuration>)``. The works’
    /// pitch notations may differ.
    ///
    /// - Parameter tables:     The tables to copy. A wall-time work has only a key table.
    /// - Parameter noteIDs:    The IDs of the notes that give the span, wherever they are in
    ///                         `source`. If there are none, nothing changes.
    /// - Parameter source:     The work the notes are in: another work, this one, or an earlier
    ///                         state of this one.
    /// - Parameter offset:     How far from the notes in `source` their copies are.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if this work or `source` does not
    ///             use wall time, or `tables` names one that only a score-time work has;
    ///             ``Work/Error/unknownNoteID(_:)`` if a note isn’t in `source`; otherwise, a
    ///             transform-failure case naming the part of `source` with the earliest note, if
    ///             `offset` would move it before time 0.
    public mutating func copyTables(_ tables: Set<CopiedTable>,
                                    spanning noteIDs: Set<NoteID>,
                                    from source: Work,
                                    movedBy offset: DirectedDuration<WallDuration>) throws(Error) {
        try ensureUnlocked()

        guard var body = content.body as? any WallTimeBody,
              let sourceBody = source.content.body as? any WallTimeBody
        else { throw .timeBasisMismatch(expected: .wall) }

        guard tables.isSubset(of: [.key])
        else { throw .timeBasisMismatch(expected: .score) }

        try Self._copyTables(tables,
                             spanning: noteIDs,
                             from: sourceBody,
                             to: &body,
                             movedBy: offset)

        content.body = body
    }

    // MARK: Private Type Methods

    private static func _copyTables(_ tables: Set<CopiedTable>,
                                    spanning noteIDs: Set<NoteID>,
                                    from sourceBody: some ScoreTimeBody,
                                    to body: inout some ScoreTimeBody,
                                    movedBy offset: DirectedDuration<ScoreDuration>) throws(Error) {
        guard let span = try _span(of: noteIDs,
                                   in: sourceBody,
                                   movedBy: offset),
              let start = span.lowerBound.moved(by: offset)
        else { return }

        let range = start..<(start + (span.upperBound - span.lowerBound))

        if tables.contains(.key) {
            body.keyTable.replaceEntries(within: span,
                                         of: sourceBody.keyTable,
                                         movedBy: offset)
        }

        if tables.contains(.meter) {
            body.meterTable.replaceEntries(within: range,
                                           with: sourceBody.meterTable,
                                           from: span.lowerBound)
        }

        if tables.contains(.tempo) {
            body.tempoMap.replaceEntries(within: range,
                                         with: sourceBody.tempoMap,
                                         from: span.lowerBound)

            _dropCutRampExtras(in: &body.tempoMap,
                               cutAt: range)
        }
    }

    private static func _copyTables(_ tables: Set<CopiedTable>,
                                    spanning noteIDs: Set<NoteID>,
                                    from sourceBody: some WallTimeBody,
                                    to body: inout some WallTimeBody,
                                    movedBy offset: DirectedDuration<WallDuration>) throws(Error) {
        guard let span = try _span(of: noteIDs,
                                   in: sourceBody,
                                   movedBy: offset)
        else { return }

        if tables.contains(.key) {
            body.keyTable.replaceEntries(within: span,
                                         of: sourceBody.keyTable,
                                         movedBy: offset)
        }
    }

    //
    // The JohnnySonic ramp extras say how long a ramp runs from its entry, and the exporter trusts
    // them over the map. A ramp that ran on past either end of `range` now stops there, so drop
    // its extras, and the exporter rebuilds it from the map.
    //
    private static func _dropCutRampExtras(in tempoMap: inout TempoMap,
                                           cutAt range: Range<ScoreTime>) {
        for entry in Array(tempoMap) where entry.scoreTime < range.upperBound {
            let cut = entry.scoreTime < range.lowerBound ? range.lowerBound : range.upperBound

            guard let ramp = rampExtras(in: entry.extras),
                  case let .double(duration)? = ramp[2].values.first,
                  entry.scoreTime.numberValue + Number(duration) > cut.numberValue
            else { continue }

            let extras = ramp.reduce(entry.extras ?? Extras()) { $0.removing($1) }

            tempoMap.update(entryID: entry.entryID,
                            tempo: entry.tempo,
                            extras: extras.isEmpty ? nil : extras)
        }
    }

    //
    // The time from the earliest attack to the latest release of the notes, where they are in
    // `body`, or `nil` if there are no notes. Throws if `offset` can't move it.
    //
    private static func _span<TimeType>(of noteIDs: Set<NoteID>,
                                        in body: some Body<TimeType, some PitchProtocol>,
                                        movedBy offset: DirectedDuration<TimeType.DurationType>) throws(Error) -> Range<TimeType>? {
        _ = try noteLocations(of: noteIDs, in: body)

        let notes = body.parts.flatMap { part in
            part.strands.flatMap(\.noteTable)
                .filter { noteIDs.contains($0.noteID) }
                .map { (partID: part.partID, attack: $0.attack, release: $0.release) }
        }

        guard let first = notes.min(by: { $0.attack < $1.attack }),
              let upper = notes.map(\.release).max()
        else { return nil }

        guard first.attack.moved(by: offset) != nil
        else {
            throw .transformFailure(kind: .move,
                                    partID: first.partID,
                                    detail: "Unable to move notes before time 0")
        }

        return first.attack..<upper
    }

    // MARK: Private Instance Methods

    private func _copyableTables(_ copy: (inout Work, CopiedTable) throws(Error) -> Void) -> Set<CopiedTable> {
        Set(CopiedTable.allCases.filter { table in
            var work = self

            do {
                try copy(&work, table)
            } catch {
                return false
            }

            switch table {
            case .key:
                return work.scoreKeyTable != scoreKeyTable || work.wallKeyTable != wallKeyTable

            case .meter:
                return work.meterTable != meterTable

            case .tempo:
                return work.tempoMap != tempoMap
            }
        })
    }
}
