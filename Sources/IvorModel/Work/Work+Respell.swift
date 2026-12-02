// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Spells the notes of this work that `scope` takes afresh, from the notes around them, as
    /// converting the work to standard pitch would.
    ///
    /// Spelling runs once for each part `scope` reaches. It reads the pitches of every strand of
    /// the part, since a part’s strands are one performer’s music, together with the notes
    /// `companions` takes from other parts, in performance order, and spells them as one
    /// sequence, as if in 12-TET. Only the notes `scope` takes get the new spellings; the part’s
    /// other notes, and the companions, just fill the context. A part is never its own companion,
    /// so the two scopes may overlap, and every part is spelled from the work as it was before
    /// respelling, so the order of the parts doesn’t matter. Converting a work to standard
    /// pitch spells the same way, with every other part as companions.
    ///
    /// Every respelled pitch names the same 12-TET key as before, so in 12-TET the work sounds
    /// as it did. A pitch with no key on the piano keeps its spelling and fills no context.
    /// Times, durations, extras and note IDs are untouched, and so are a note’s grace and
    /// written partner pitches apart from their spelling.
    ///
    /// - Parameter scope:      The notes to respell. Defaults to ``Work/Scope/all``.
    /// - Parameter companions: The notes of other parts to spell alongside. Defaults to none.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/pitchNotationMismatch(expected:)`` if this work does not use
    ///             standard pitch notation; an unknown-ID case if `scope` or `companions` names
    ///             something not in this work.
    public mutating func respell(scope: Scope = .all,
                                 alongside companions: Scope = Scope(parts: [])) throws(Error) {
        try ensureUnlocked()

        guard content.body.pitchNotation == .standard
        else { throw Error.pitchNotationMismatch(expected: .standard) }

        var body = content.body

        try Self._respellParts(&body,
                               scope: scope,
                               companions: companions)

        content.body = body
    }

    // MARK: Private Type Methods

    //
    // The notes `selection` takes of other parts' strands, as note tables to spell alongside.
    //
    private static func _companionTables<TimeType: TimeProtocol>(of part: Part<TimeType, Pitch>,
                                                                 selection: PartSelection) -> [NoteTable<TimeType, Pitch>] {
        part.strands.compactMap { strand in
            switch selection {
            case let .strands(strandSelections):
                switch strandSelections[strand.strandID] {
                case let .notes(noteIDs):
                    NoteTable(notes: strand.noteTable.notes.filter { noteIDs.contains($0.noteID) })

                case .whole:
                    strand.noteTable

                case nil:
                    nil
                }

            case .whole:
                strand.noteTable
            }
        }
    }

    //
    // `part`'s notes that `selection` takes, spelled afresh alongside `companionTables`.
    //
    private static func _respelled<TimeType: TimeProtocol>(_ part: Part<TimeType, Pitch>,
                                                           selection: PartSelection,
                                                           companionTables: [NoteTable<TimeType, Pitch>]) -> Part<TimeType, Pitch> {
        let ownTables = part.strands.map(\.noteTable)

        //
        // The spelling closure never fails, so neither does the conversion.
        //
        guard let spelledTables = convertPitches(in: ownTables,
                                                 using: _spell,
                                                 alongside: companionTables,
                                                 dropsUnconvertibleNotes: false,
                                                 keepsNoteIDs: true)
        else { return part }

        var newPart = part

        for (index, strand) in part.strands.enumerated() {
            let strandSelection: StrandSelection? = switch selection {
            case let .strands(strandSelections):
                strandSelections[strand.strandID]

            case .whole:
                .whole
            }

            switch strandSelection {
            case let .notes(noteIDs):
                let notes = zip(strand.noteTable.notes, spelledTables[index].notes).map { oldNote, newNote in
                    noteIDs.contains(oldNote.noteID) ? newNote : oldNote
                }

                newPart.strands[index].noteTable = NoteTable(notes: notes)

            case .whole:
                newPart.strands[index].noteTable = spelledTables[index]

            case nil:
                break
            }
        }

        return newPart
    }

    //
    // Respells every part `scope` reaches, each alongside what `companions` takes of the other
    // parts, all read from `body` as it was before.
    //
    private static func _respellParts<WorkBody: Body>(_ body: inout WorkBody,
                                                      scope: Scope,
                                                      companions: Scope) throws(Error) {
        guard let parts = body.parts as? [Part<WorkBody.TimeType, Pitch>]
        else { preconditionFailure("The work doesn’t use standard pitch notation") }

        let resolution = try scope.resolved(in: body)
        let companionResolution = try companions.resolved(in: body)

        let newParts = parts.map { part in
            guard let selection = resolution.selections[part.partID]
            else { return part }

            let companionTables = parts.flatMap { other in
                guard other.partID != part.partID,
                      let otherSelection = companionResolution.selections[other.partID]
                else { return [NoteTable<WorkBody.TimeType, Pitch>]() }

                return _companionTables(of: other,
                                        selection: otherSelection)
            }

            return _respelled(part,
                              selection: selection,
                              companionTables: companionTables)
        }

        guard let bodyParts = newParts as? [Part<WorkBody.TimeType, WorkBody.PitchType>]
        else { preconditionFailure("The work doesn’t use standard pitch notation") }

        body.parts = bodyParts
    }

    //
    // `pitches` spelled afresh as one sequence, by context, as if in 12-TET. A pitch with no key
    // on the piano keeps its spelling and is left out of the sequence.
    //
    private static func _spell(_ pitches: [Pitch]) -> [Pitch?] {
        let keys = StandardToKeyboardPitchConverter().convert(pitches)
        var spelled = KeyboardToStandardPitchConverter().convert(keys.compactMap(\.self)).makeIterator()

        return zip(pitches, keys).map { pitch, key in
            guard key != nil,
                  let newPitch = spelled.next()
            else { return pitch }

            return newPitch ?? pitch
        }
    }
}
