// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

internal import IvorInstrument
internal import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Copies notes into new strands of a part of this score-time work, and moves the copies.
    ///
    /// Each strand of `source` with copied notes gives one new strand, of the same name, after
    /// the part’s last. The copies follow the part’s instrument table and dynamic map, unless
    /// `keepingInstrumentAndDynamics` gives each new strand its own: those its notes follow in
    /// `source`, cut to the span of the notes copied from their part, along with the strand’s
    /// balance and extras. Instruments are matched, and slurs split, as
    /// ``copyNotesToNewParts(_:from:movedBy:)-(_,_,DirectedDuration<ScoreDuration>)`` describes. Rolled copies get fresh
    /// arpeggio groups in the part. Pan, pedals, harp pedals, harp muffles and marks belong to a
    /// whole part, so they stay behind.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to copy, wherever they are in `source`. If
    ///                         there are none, nothing is added.
    /// - Parameter source:     The work the notes are in: another work, this one, or an earlier
    ///                         state of this one.
    /// - Parameter partID:     The ID of the part of this work to add the strands to.
    /// - Parameter keepingInstrumentAndDynamics:   Whether the copies keep the instruments,
    ///                                             dynamics and balance they have in `source`.
    ///                                             Defaults to `false`.
    /// - Parameter offset:     How far to move the copies from where the notes are in `source`.
    ///
    /// - Returns:  The IDs of the copies, and of the new strands.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if this work or `source` does not
    ///             use score time; ``Work/Error/pitchNotationMismatch(expected:)`` if `source`
    ///             doesn’t share this work’s pitch notation; ``Work/Error/unknownPartID(_:)`` if
    ///             the part isn’t in this work; ``Work/Error/unknownNoteID(_:)`` if a note isn’t
    ///             in `source`; otherwise, a transform-failure case naming the part of `source`
    ///             whose copies can’t be moved by `offset`.
    @discardableResult
    public mutating func copyNotes(_ noteIDs: Set<NoteID>,
                                   from source: Work,
                                   toNewStrandsOf partID: PartID,
                                   keepingInstrumentAndDynamics: Bool = false,
                                   movedBy offset: DirectedDuration<ScoreDuration>) throws(Error) -> CopiedNotes {
        try _copyNotes(noteIDs,
                       from: source,
                       to: .newStrands(partID: partID,
                                       keepsInstrumentAndDynamics: keepingInstrumentAndDynamics),
                       movedBy: offset)
    }

    /// Copies notes into new strands of a part of this wall-time work, and moves the copies.
    ///
    /// Each strand of `source` with copied notes gives one new strand, of the same name, after
    /// the part’s last. The copies follow the part’s instrument table and dynamic map, unless
    /// `keepingInstrumentAndDynamics` gives each new strand its own: those its notes follow in
    /// `source`, cut to the span of the notes copied from their part, along with the strand’s
    /// balance and extras. Instruments are matched, and slurs split, as
    /// ``copyNotesToNewParts(_:from:movedBy:)-(_,_,DirectedDuration<WallDuration>)`` describes. Rolled copies get fresh
    /// arpeggio groups in the part. Pan, pedals, harp pedals, harp muffles and marks belong to a
    /// whole part, so they stay behind.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to copy, wherever they are in `source`. If
    ///                         there are none, nothing is added.
    /// - Parameter source:     The work the notes are in: another work, this one, or an earlier
    ///                         state of this one.
    /// - Parameter partID:     The ID of the part of this work to add the strands to.
    /// - Parameter keepingInstrumentAndDynamics:   Whether the copies keep the instruments,
    ///                                             dynamics and balance they have in `source`.
    ///                                             Defaults to `false`.
    /// - Parameter offset:     How far to move the copies from where the notes are in `source`.
    ///
    /// - Returns:  The IDs of the copies, and of the new strands.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if this work or `source` does not
    ///             use wall time; ``Work/Error/pitchNotationMismatch(expected:)`` if `source`
    ///             doesn’t share this work’s pitch notation; ``Work/Error/unknownPartID(_:)`` if
    ///             the part isn’t in this work; ``Work/Error/unknownNoteID(_:)`` if a note isn’t
    ///             in `source`; otherwise, a transform-failure case naming the part of `source`
    ///             whose copies can’t be moved by `offset`.
    @discardableResult
    public mutating func copyNotes(_ noteIDs: Set<NoteID>,
                                   from source: Work,
                                   toNewStrandsOf partID: PartID,
                                   keepingInstrumentAndDynamics: Bool = false,
                                   movedBy offset: DirectedDuration<WallDuration>) throws(Error) -> CopiedNotes {
        try _copyNotes(noteIDs,
                       from: source,
                       to: .newStrands(partID: partID,
                                       keepsInstrumentAndDynamics: keepingInstrumentAndDynamics),
                       movedBy: offset)
    }

    /// Copies notes into new parts of this score-time work, with what their own parts have in force
    /// while they sound, and moves the copies.
    ///
    /// Each part of `source` with copied notes gives one new part, after this work’s last, with
    /// one strand for each of its strands that has any. The new part takes that part’s name,
    /// interpretation rules, target grade and extras, and its strands their names, balances and
    /// extras. Every table comes too, cut to the span from the first copied note’s attack to the
    /// last one’s release, so that the copies play as the notes did: a dynamic or pan ramp keeps
    /// its value at each edge, and a pedal still down at the end keeps its release. A slur with
    /// only one end copied is dropped. The rules and target grade of `source` itself stay behind,
    /// and so do its tempo map, meter table and key table, which
    /// ``copyTables(_:spanning:from:movedBy:)-(_,_,_,DirectedDuration<ScoreDuration>)`` can bring.
    ///
    /// Each instrument the tables name is this work’s own definition, if `source` is an earlier
    /// state of this work that still has it; otherwise an equal definition of this work, or else
    /// a copy added to it. Patch tables come along only within one work.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to copy, wherever they are in `source`. If
    ///                         there are none, nothing is added.
    /// - Parameter source:     The work the notes are in: another work, this one, or an earlier
    ///                         state of this one.
    /// - Parameter offset:     How far to move the copies, and their tables, from where the notes
    ///                         are in `source`.
    ///
    /// - Returns:  The IDs of the copies, and of the new parts and strands.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if this work or `source` does not
    ///             use score time; ``Work/Error/pitchNotationMismatch(expected:)`` if `source`
    ///             doesn’t share this work’s pitch notation; ``Work/Error/unknownNoteID(_:)`` if
    ///             a note isn’t in `source`; otherwise, a transform-failure case naming the part
    ///             of `source` whose copies can’t be moved by `offset`.
    @discardableResult
    public mutating func copyNotesToNewParts(_ noteIDs: Set<NoteID>,
                                             from source: Work,
                                             movedBy offset: DirectedDuration<ScoreDuration>) throws(Error) -> CopiedNotes {
        try _copyNotes(noteIDs,
                       from: source,
                       to: .newParts,
                       movedBy: offset)
    }

    /// Copies notes into new parts of this wall-time work, with what their own parts have in force
    /// while they sound, and moves the copies.
    ///
    /// Each part of `source` with copied notes gives one new part, after this work’s last, with
    /// one strand for each of its strands that has any. The new part takes that part’s name,
    /// interpretation rules, target grade and extras, and its strands their names, balances and
    /// extras. Every table comes too, cut to the span from the first copied note’s attack to the
    /// last one’s release, so that the copies play as the notes did: a dynamic or pan ramp keeps
    /// its value at each edge, and a pedal still down at the end keeps its release. A slur with
    /// only one end copied is dropped. The rules and target grade of `source` itself stay behind,
    /// and so does its key table, which
    /// ``copyTables(_:spanning:from:movedBy:)-(_,_,_,DirectedDuration<WallDuration>)`` can bring.
    ///
    /// Each instrument the tables name is this work’s own definition, if `source` is an earlier
    /// state of this work that still has it; otherwise an equal definition of this work, or else
    /// a copy added to it. Patch tables come along only within one work.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to copy, wherever they are in `source`. If
    ///                         there are none, nothing is added.
    /// - Parameter source:     The work the notes are in: another work, this one, or an earlier
    ///                         state of this one.
    /// - Parameter offset:     How far to move the copies, and their tables, from where the notes
    ///                         are in `source`.
    ///
    /// - Returns:  The IDs of the copies, and of the new parts and strands.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if this work or `source` does not
    ///             use wall time; ``Work/Error/pitchNotationMismatch(expected:)`` if `source`
    ///             doesn’t share this work’s pitch notation; ``Work/Error/unknownNoteID(_:)`` if
    ///             a note isn’t in `source`; otherwise, a transform-failure case naming the part
    ///             of `source` whose copies can’t be moved by `offset`.
    @discardableResult
    public mutating func copyNotesToNewParts(_ noteIDs: Set<NoteID>,
                                             from source: Work,
                                             movedBy offset: DirectedDuration<WallDuration>) throws(Error) -> CopiedNotes {
        try _copyNotes(noteIDs,
                       from: source,
                       to: .newParts,
                       movedBy: offset)
    }

    // MARK: Private Type Methods

    //
    // `part`, whose notes are to land in strands of another part, with nothing but its strands to
    // bring: each with the tables its notes follow as its own, or, unless `keepsTables`, with
    // only its name and notes.
    //
    private static func _strandsOnly<TimeType, PitchType>(_ part: Part<TimeType, PitchType>,
                                                          keepsTables: Bool) -> Part<TimeType, PitchType> {
        Part(name: part.name,
             strands: part.strands.map { strand in
                 Strand(strandID: strand.strandID,
                        name: strand.name,
                        noteTable: strand.noteTable,
                        instrumentTable: keepsTables ? part.instrumentTable(for: strand) : nil,
                        dynamicMap: keepsTables ? part.dynamicMap(for: strand) : nil,
                        balance: keepsTables ? strand.balance : 0,
                        extras: keepsTables ? strand.extras : nil)
             })
    }

    // MARK: Private Instance Methods

    //
    // `part`, from `source`, with its instrument tables naming instruments of this work, to which
    // any it lacks are added. `source`'s gaps become entries for `source`'s default, since a gap
    // here would mean this work's.
    //
    private mutating func _bringingInstruments<TimeType, PitchType>(of part: Part<TimeType, PitchType>,
                                                                    from source: Work) throws(Error) -> Part<TimeType, PitchType> {
        let filled = part.changingInstrumentTables { $0.fillingGaps(with: source.defaultInstrumentID) }
        var newIDs: [InstrumentID: InstrumentID] = [:]

        for instrumentID in filled.referencedInstrumentIDs {
            newIDs[instrumentID] = try _instrumentID(matching: instrumentID,
                                                     in: source)
        }

        return filled.changingInstrumentTables { $0.mappingInstrumentIDs(newIDs) }
    }

    //
    // Copies the notes into `body`, this work's content, and makes the result its content. Works
    // on a copy of this work, so that a failure changes nothing, added instruments included.
    //
    private mutating func _copyNotes<WorkBody: Body>(_ noteIDs: Set<NoteID>,
                                                     from source: Work,
                                                     to destination: NoteCopyDestination,
                                                     in body: WorkBody,
                                                     movedBy offset: DirectedDuration<WorkBody.TimeType.DurationType>) throws(Error) -> CopiedNotes {
        let sourceBody = try Self.matchingBody(source.content.body, to: body)
        var body = body
        var copied = CopiedNotes()
        var edited = self
        var sourcePartIDs: [PartID: PartID] = [:]

        if case let .newStrands(partID, _) = destination {
            _ = try Self.partIndex(of: partID, in: body)
        }

        _ = try Self.noteLocations(of: noteIDs, in: sourceBody)

        for sourcePart in sourceBody.parts {
            guard var taken = sourcePart.takingNotes(noteIDs)
            else { continue }

            do {
                try taken.move(by: offset)
            } catch {
                throw Self.wrapped(error: error,
                                   kind: .move,
                                   partID: sourcePart.partID)
            }

            let (part, newNoteIDs) = taken.renewingIDs()

            copied.noteIDs.merge(newNoteIDs) { $1 }
            copied.strandIDs += part.strandIDs

            switch destination {
            case .newParts:
                try body.parts.append(edited._bringingInstruments(of: part, from: source))
                copied.partIDs.append(part.partID)
                sourcePartIDs[part.partID] = sourcePart.partID

            case let .newStrands(partID, keepsTables):
                let index = try Self.partIndex(of: partID, in: body)
                let arriving = try edited._bringingInstruments(of: Self._strandsOnly(part, keepsTables: keepsTables),
                                                               from: source)

                body.parts[index].strands += arriving.regroupingArpeggios(from: body.parts[index].unusedArpeggioGroup).strands
            }
        }

        try edited.editingContent { content throws(Error) in
            content.body = body
        }

        if source.workID == workID {
            for (partID, sourcePartID) in sourcePartIDs {
                edited.copyPartTables(from: sourcePartID,
                                      to: partID)
            }
        }

        self = edited

        return copied
    }

    private mutating func _copyNotes(_ noteIDs: Set<NoteID>,
                                     from source: Work,
                                     to destination: NoteCopyDestination,
                                     movedBy offset: DirectedDuration<ScoreDuration>) throws(Error) -> CopiedNotes {
        try ensureUnlocked()

        guard let body = content.body as? any ScoreTimeBody
        else { throw .timeBasisMismatch(expected: .score) }

        return try _copyNotes(noteIDs,
                              from: source,
                              to: destination,
                              in: body,
                              movedBy: offset)
    }

    private mutating func _copyNotes(_ noteIDs: Set<NoteID>,
                                     from source: Work,
                                     to destination: NoteCopyDestination,
                                     movedBy offset: DirectedDuration<WallDuration>) throws(Error) -> CopiedNotes {
        try ensureUnlocked()

        guard let body = content.body as? any WallTimeBody
        else { throw .timeBasisMismatch(expected: .wall) }

        return try _copyNotes(noteIDs,
                              from: source,
                              to: destination,
                              in: body,
                              movedBy: offset)
    }

    //
    // The identity here of the instrument `instrumentID` names in `source`: the same one, if
    // `source` is this work or an earlier state of it and the definition is still here, even if
    // edited since; otherwise an equal definition's, or a copy's, added to this work.
    //
    private mutating func _instrumentID(matching instrumentID: InstrumentID,
                                        in source: Work) throws(Error) -> InstrumentID {
        if source.workID == workID,
           instruments[instrumentID] != nil {
            return instrumentID
        }

        guard let instrument = source.instruments[instrumentID]
        else { throw .unknownInstrumentID(instrumentID) }

        if let equalID = self.instrumentID(equalTo: instrument) {
            return equalID
        }

        return try addInstrument(instrument)
    }
}
