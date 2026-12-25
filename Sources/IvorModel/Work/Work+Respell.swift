// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Spells the notes of this work that `scope` takes afresh, from the notes around them, as
    /// converting the work to standard pitch would.
    ///
    /// Each part `scope` reaches is spelled from the pitches of all its strands, since a part’s
    /// strands are one performer’s music, together with the notes `companions` takes from other
    /// parts. They are spelled as one sequence, in performance order and as if in 12-TET, and the
    /// notes’ times count too: a note takes its name partly from the note it moves to. Only the
    /// notes `scope` takes get the new spellings; the part’s other notes, and the companions, just
    /// fill the context. A part is never its own companion, so the two scopes may overlap, and
    /// every part is spelled from the work as it was before respelling, so the order of the parts
    /// doesn’t matter. Converting a work to standard pitch spells the same way, with every other
    /// part as companions.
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
    // The notes `selection` takes of a part, a table for each strand: empty for a strand it takes
    // nothing of.
    //
    private static func _noteTables<TimeType: TimeProtocol>(of part: Part<TimeType, Pitch>,
                                                            selection: PartSelection?) -> [NoteTable<TimeType, Pitch>] {
        part.strands.map { strand in
            switch _strandSelection(of: strand.strandID, in: selection) {
            case let .notes(noteIDs):
                NoteTable(notes: strand.noteTable.notes.filter { noteIDs.contains($0.noteID) })

            case .whole:
                strand.noteTable

            case nil:
                NoteTable()
            }
        }
    }

    //
    // `part` with the notes `selection` takes replaced by those of `spelledTables`, which hold
    // all of its notes, spelled afresh.
    //
    private static func _respelled<TimeType: TimeProtocol>(_ part: Part<TimeType, Pitch>,
                                                           selection: PartSelection,
                                                           spelledTables: [NoteTable<TimeType, Pitch>]) -> Part<TimeType, Pitch> {
        var newPart = part

        for (index, strand) in part.strands.enumerated() {
            switch _strandSelection(of: strand.strandID, in: selection) {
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
        typealias Notes = NoteTable<WorkBody.TimeType, Pitch>

        guard let parts = body.parts as? [Part<WorkBody.TimeType, Pitch>]
        else { preconditionFailure("The work doesn’t use standard pitch notation") }

        let resolution = try scope.resolved(in: body)
        let companionResolution = try companions.resolved(in: body)
        var newParts = parts

        //
        // Parts that hear the same notes share one spelling of them: with every part as
        // companions, that's all of them.
        //
        var heard: [PartSelection?] = []
        var spelled: [[Notes]?] = []

        for (index, part) in parts.enumerated() {
            guard let selection = resolution.selections[part.partID]
            else { continue }

            var hears = parts.map { companionResolution.selections[$0.partID] }

            hears[index] = .whole

            if spelled.isEmpty || hears != heard {
                heard = hears
                spelled = convertPitches(in: zip(parts, hears).map { _noteTables(of: $0, selection: $1) },
                                         using: _spell,
                                         dropsUnconvertibleNotes: false,
                                         keepsNoteIDs: true)
            }

            //
            // The spelling closure never fails, so neither does the conversion.
            //
            guard let spelledTables = spelled[index]
            else { continue }

            newParts[index] = _respelled(part,
                                         selection: selection,
                                         spelledTables: spelledTables)
        }

        guard let bodyParts = newParts as? [Part<WorkBody.TimeType, WorkBody.PitchType>]
        else { preconditionFailure("The work doesn’t use standard pitch notation") }

        body.parts = bodyParts
    }

    //
    // `pitches` spelled afresh as one sequence, by context, as if in 12-TET. A pitch with no key
    // on the piano keeps its spelling and is left out of the sequence.
    //
    private static func _spell(_ pitches: [Pitch],
                               contexts: [NoteContext]) -> [Pitch?] {
        let keys = StandardToKeyboardPitchConverter().convert(pitches)
        let keyContexts = zip(keys, contexts).compactMap { $0 == nil ? nil : $1 }
        var spelled = KeyboardToStandardPitchConverter().convert(keys.compactMap(\.self),
                                                                 contexts: keyContexts).makeIterator()

        return zip(pitches, keys).map { pitch, key in
            guard key != nil,
                  let newPitch = spelled.next()
            else { return pitch }

            return newPitch ?? pitch
        }
    }

    //
    // What `selection` takes of one strand, or `nil` for nothing.
    //
    private static func _strandSelection(of strandID: StrandID,
                                         in selection: PartSelection?) -> StrandSelection? {
        switch selection {
        case let .strands(strandSelections):
            strandSelections[strandID]

        case .whole:
            .whole

        case nil:
            nil
        }
    }
}
