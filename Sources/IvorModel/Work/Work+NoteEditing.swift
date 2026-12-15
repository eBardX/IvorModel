// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Copies notes of another work into a strand of this one, under new IDs, as
    /// ``copyNotes(_:to:)`` copies them within a work. Every rolled copy gets a fresh arpeggio
    /// group in the strand’s part. No table comes with the notes.
    ///
    /// `source` can be an earlier state of this work, such as a snapshot taken when the notes were
    /// copied, so notes since removed can still be pasted.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to copy, wherever they are in `source`.
    /// - Parameter source:     The work the notes are in.
    /// - Parameter strandID:   The ID of the strand of this work to copy them into.
    ///
    /// - Returns:  The ID of each copy, by the ID of the note it copies.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` or
    ///             ``Work/Error/pitchNotationMismatch(expected:)`` if `source` doesn’t share this
    ///             work’s time basis and pitch notation; ``Work/Error/unknownNoteID(_:)`` if a
    ///             note isn’t in `source`; ``Work/Error/unknownStrandID(_:)`` if the strand isn’t
    ///             in this work.
    @discardableResult
    public mutating func copyNotes(_ noteIDs: Set<NoteID>,
                                   from source: Work,
                                   to strandID: StrandID) throws(Error) -> [NoteID: NoteID] {
        let sourceBody = source.content.body

        return try editingContent { content throws(Error) in
            try Self._copyNotes(noteIDs, from: sourceBody, to: strandID, in: &content.body)
        }
    }

    /// Copies notes into a strand, under new IDs. The copies keep their times, pitches, extras
    /// and ornamentation, and take on the instrument and dynamics of the strand they land in.
    /// Copies of rolled notes from another part get fresh arpeggio groups in the strand’s part.
    /// A copy whose slur partner isn’t copied with it drops its half of the slur, and a copied
    /// slur whose ID the strand’s slurs already use gets an unused one.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to copy, wherever they are in this work.
    /// - Parameter strandID:   The ID of the strand to copy them into.
    ///
    /// - Returns:  The ID of each copy, by the ID of the note it copies.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` or ``Work/Error/unknownStrandID(_:)`` if an
    ///             ID isn’t in this work.
    @discardableResult
    public mutating func copyNotes(_ noteIDs: Set<NoteID>,
                                   to strandID: StrandID) throws(Error) -> [NoteID: NoteID] {
        try editingContent { content throws(Error) in
            try Self._bringNotes(noteIDs, to: strandID, copying: true, in: &content.body)
        }
    }

    /// Merges strands of one part into the first of them in score order, which keeps its name,
    /// its own tables, its balance and its extras. The others’ notes move into it, keeping their
    /// IDs, and the others are removed.
    ///
    /// - Parameter strandIDs:  The IDs of the strands to merge.
    ///
    /// - Returns:  The ID of the strand they merged into, or `nil` if `strandIDs` is empty.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownStrandID(_:)`` if an ID isn’t in this work;
    ///             ``Work/Error/strandsInDifferentParts`` if the strands aren’t all in one part.
    @discardableResult
    public mutating func mergeStrands(_ strandIDs: Set<StrandID>) throws(Error) -> StrandID? {
        try editingContent { content throws(Error) in
            try Self._mergeStrands(strandIDs, in: &content.body)
        }
    }

    /// Moves notes into a strand, of the same part or another. Each note keeps its ID, times,
    /// pitches, extras and ornamentation, and takes on the instrument and dynamics of the strand
    /// it lands in; no table moves. A rolled note moved to another part leaves its arpeggio
    /// group and gets a fresh one there, shared with the notes of its group that move with it.
    /// A slur can’t span strands, so a slur with one end moved and the other left behind is
    /// dropped from both, and a moved slur whose ID the strand’s slurs already use gets an
    /// unused one.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to move, wherever they are in this work.
    /// - Parameter strandID:   The ID of the strand to move them into.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` or ``Work/Error/unknownStrandID(_:)`` if an
    ///             ID isn’t in this work.
    public mutating func moveNotes(_ noteIDs: Set<NoteID>,
                                   to strandID: StrandID) throws(Error) {
        try editingContent { content throws(Error) in
            _ = try Self._bringNotes(noteIDs, to: strandID, copying: false, in: &content.body)
        }
    }

    /// Removes notes, wherever they are in this work. A slur that loses one end is dropped from
    /// the note at its other end.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to remove.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` if an ID isn’t in this work.
    public mutating func removeNotes(_ noteIDs: Set<NoteID>) throws(Error) {
        try editingContent { content throws(Error) in
            try Self._removeNotes(noteIDs, from: &content.body)
        }
    }

    /// Splits the notes a scope takes out of a strand into a new strand beside it.
    ///
    /// The new strand copies the source’s own instrument table, dynamic map and extras, so
    /// nothing sounds or exports differently until they’re changed. It goes above the source when
    /// it takes the upper pitches (its lowest at least the highest left behind), and after it
    /// otherwise. The notes keep their IDs. A slur with one end on each side of the split is
    /// dropped from both.
    ///
    /// - Parameter strandID:   The ID of the strand to split.
    /// - Parameter scope:      The notes to split off. Build it with
    ///                         ``Work/scope(matching:within:)`` to split by time or pitch.
    ///
    /// - Returns:  The new strand’s ID.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked; an unknown-ID case if
    ///             an ID isn’t in this work; ``Work/Error/scopeOutsideStrand(_:)`` if `scope`
    ///             takes anything outside the strand.
    @discardableResult
    public mutating func splitStrand(_ strandID: StrandID,
                                     scope: Scope) throws(Error) -> StrandID {
        try editingContent { content throws(Error) in
            try Self._splitStrand(strandID, scope: scope, in: &content.body)
        }
    }

    // MARK: Private Type Methods

    //
    // Moves (or copies, under new IDs) the notes `noteIDs` names into the strand `strandID`
    // names. Rolled notes from another part get fresh arpeggio groups in the strand's part, one
    // for each group they came from. Returns each copy's ID by its original's (none for a move).
    //
    private static func _bringNotes<WorkBody: Body>(_ noteIDs: Set<NoteID>,
                                                    to strandID: StrandID,
                                                    copying: Bool,
                                                    in body: inout WorkBody) throws(Error) -> [NoteID: NoteID] {
        let destination = try strandLocation(of: strandID, in: body)
        var arrivals = NoteArrivals<WorkBody.TimeType, WorkBody.PitchType>(body: body, destination: destination)

        for (source, sourceNoteIDs) in try _bySource(noteLocations(of: noteIDs, in: body)) {
            let isDestination = source.part == destination.part && source.strand == destination.strand

            if isDestination, !copying {
                continue
            }

            let (taken, kept) = body.parts[source.part].strands[source.strand].noteTable.partitionedSplittingSlurs(by: sourceNoteIDs)

            if !copying {
                body.parts[source.part].strands[source.strand].noteTable = kept
            }

            arrivals.add(taken,
                         renewingNoteIDs: copying,
                         regroupingArpeggios: source.part != destination.part)
        }

        arrivals.land(in: &body)

        return arrivals.copies
    }

    //
    // The notes `locations` places, by the strand they're in, in score order, so that fresh
    // arpeggio groups are given in a fixed order.
    //
    private static func _bySource(_ locations: [NoteID: (part: Int, strand: Int)]) -> [(key: (part: Int, strand: Int), value: Set<NoteID>)] {
        var byStrand: [Int: [Int: Set<NoteID>]] = [:]

        for (noteID, location) in locations {
            byStrand[location.part, default: [:]][location.strand, default: []].insert(noteID)
        }

        return byStrand.sorted { $0.key < $1.key }.flatMap { part, strands in
            strands.sorted { $0.key < $1.key }.map { (key: (part: part, strand: $0.key), value: $0.value) }
        }
    }

    //
    // Copies the notes `noteIDs` names in `sourceBody`, another work's, under new IDs, into the
    // strand `strandID` names. Every rolled copy gets a fresh arpeggio group in the strand's part,
    // one for each group it came from, since groups belong to a part of one work.
    //
    private static func _copyNotes<WorkBody: Body>(_ noteIDs: Set<NoteID>,
                                                   from sourceBody: any Body,
                                                   to strandID: StrandID,
                                                   in body: inout WorkBody) throws(Error) -> [NoteID: NoteID] {
        guard let sourceBody = sourceBody as? WorkBody
        else {
            if sourceBody.timeBasis != body.timeBasis {
                throw .timeBasisMismatch(expected: body.timeBasis)
            }

            throw .pitchNotationMismatch(expected: body.pitchNotation)
        }

        var arrivals = try NoteArrivals<WorkBody.TimeType, WorkBody.PitchType>(body: body, destination: strandLocation(of: strandID, in: body))

        for (source, sourceNoteIDs) in try _bySource(noteLocations(of: noteIDs, in: sourceBody)) {
            arrivals.add(sourceBody.parts[source.part].strands[source.strand].noteTable.partitionedSplittingSlurs(by: sourceNoteIDs).taken,
                         renewingNoteIDs: true,
                         regroupingArpeggios: true)
        }

        arrivals.land(in: &body)

        return arrivals.copies
    }

    private static func _mergeStrands(_ strandIDs: Set<StrandID>,
                                      in body: inout some Body) throws(Error) -> StrandID? {
        var locations: [(part: Int, strand: Int)] = []

        for strandID in strandIDs.sorted(by: { $0.stringValue < $1.stringValue }) {
            try locations.append(strandLocation(of: strandID, in: body))
        }

        guard let partIndex = locations.first?.part
        else { return nil }

        guard locations.allSatisfy({ $0.part == partIndex })
        else { throw .strandsInDifferentParts }

        let indices = locations.map(\.strand).sorted()
        let survivor = indices[0]

        for index in indices.dropFirst().reversed() {
            let strand = body.parts[partIndex].strands.remove(at: index)

            body.parts[partIndex].strands[survivor].noteTable.merge(with: strand.noteTable)
        }

        return body.parts[partIndex].strands[survivor].strandID
    }

    private static func _removeNotes(_ noteIDs: Set<NoteID>,
                                     from body: inout some Body) throws(Error) {
        for (source, sourceNoteIDs) in try _bySource(noteLocations(of: noteIDs, in: body)) {
            body.parts[source.part].strands[source.strand].noteTable = body.parts[source.part]
                .strands[source.strand].noteTable.partitionedSplittingSlurs(by: sourceNoteIDs).kept
        }
    }

    private static func _splitStrand(_ strandID: StrandID,
                                     scope: Scope,
                                     in body: inout some Body) throws(Error) -> StrandID {
        let location = try strandLocation(of: strandID, in: body)
        let part = body.parts[location.part]
        let strand = part.strands[location.strand]
        var noteIDs: Set<NoteID>?

        for (partID, selection) in try scope.resolved(in: body).selections {
            guard partID == part.partID
            else { throw .scopeOutsideStrand(strandID) }

            switch selection {
            case let .strands(strandSelections):
                guard let strandSelection = strandSelections[strandID],
                      strandSelections.count == 1
                else { throw .scopeOutsideStrand(strandID) }

                noteIDs = strandSelection.noteIDs ?? Set(strand.noteTable.map(\.noteID))

            case .whole:
                guard part.strands.count == 1
                else { throw .scopeOutsideStrand(strandID) }

                noteIDs = Set(strand.noteTable.map(\.noteID))
            }
        }

        let (taken, kept) = strand.noteTable.partitionedSplittingSlurs(by: noteIDs ?? [])
        let newStrand = Strand(strandID: StrandID(),
                               name: "",
                               noteTable: taken,
                               instrumentTable: strand.instrumentTable,
                               dynamicMap: strand.dynamicMap,
                               balance: strand.balance,
                               extras: strand.extras)
        let takesUpperPitches = if let takenRange = taken.pitchRange,
                                   let keptRange = kept.pitchRange {
            takenRange.lowerBound >= keptRange.upperBound
        } else {
            false
        }

        body.parts[location.part].strands[location.strand].noteTable = kept
        body.parts[location.part].strands.insert(newStrand,
                                                 at: takesUpperPitches ? location.strand : location.strand + 1)

        return newStrand.strandID
    }
}
