// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Generates notes from a template into a new strand of this work.
    ///
    /// The work’s tempo map, meter table and key table stay as they are; those of the template’s
    /// ``Template/sourceContext`` aren’t used. A new part starts out at the source context’s
    /// dynamic level and pan position, and plays its instrument: an equal one already in the work,
    /// or else a copy added to it. A new strand of a part there already follows that part’s
    /// instrument table and dynamic map.
    ///
    /// The same template, recipe and seed give the same notes as
    /// ``Template/generateWork(name:partName:options:seed:mixingWith:)``. The recipe, seed and
    /// start are recorded in ``strandGenerations``, so that
    /// ``regenerateStrand(_:from:options:seed:)`` can generate the strand again. If nothing is
    /// generated, the new strand is empty.
    ///
    /// - Parameter template:       The template to generate from.
    /// - Parameter destination:    Where to put the strand.
    /// - Parameter start:          Where in this work the generated music starts.
    /// - Parameter options:        The recipe to generate with.
    /// - Parameter seed:           The seed for the random choices made during generation.
    /// - Parameter others:         The templates the recipe mixes in. May hold more. Defaults to
    ///                             none.
    ///
    /// - Returns:  The ID of the new strand.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/timeBasisMismatch(expected:)`` if `template` or `start` doesn’t
    ///             share this work’s time basis; ``Work/Error/pitchNotationMismatch(expected:)`` if
    ///             `template` doesn’t share its pitch notation; ``Work/Error/unknownPartID(_:)`` if
    ///             the part to add to isn’t in this work; otherwise, a ``Template/Error`` as
    ///             ``Template/generateWork(name:partName:options:seed:mixingWith:)`` describes. The
    ///             work is then unchanged.
    @discardableResult
    public mutating func generateStrand(from template: Template,
                                        into destination: StrandDestination,
                                        startingAt start: StrandGeneration.Start,
                                        options: Template.AnyGenerationOptions,
                                        seed: UInt64,
                                        mixingWith others: [Template] = []) throws -> StrandID {
        try ensureUnlocked()

        guard template.timeBasis == timeBasis,
              start.timeBasis == timeBasis
        else { throw Error.timeBasisMismatch(expected: timeBasis) }

        guard template.pitchNotation == pitchNotation
        else { throw Error.pitchNotationMismatch(expected: pitchNotation) }

        if case let .newStrand(_, partID) = destination,
           index(ofPartID: partID) == nil {
            throw Error.unknownPartID(partID)
        }

        let generated = try template.generateWork(name: "",
                                                  partName: "",
                                                  options: options,
                                                  seed: seed,
                                                  mixingWith: others)

        //
        // Works on a copy, so that a failure changes nothing, an added instrument included.
        //
        var edited = self

        let strandID = try edited._addStrand(of: generated,
                                             to: destination,
                                             startingAt: start,
                                             in: content.body)

        edited._record(StrandGeneration(strandID: strandID,
                                        template: Template.OtherTemplate(template),
                                        options: options,
                                        seed: seed,
                                        start: start))

        self = edited

        return strandID
    }

    /// Generates new notes into a strand that was generated from a template, in place of those it
    /// has.
    ///
    /// The strand keeps its ID, name, balance, extras, and its own instrument table and dynamic
    /// map, if any. Its record in ``strandGenerations`` takes the new recipe and seed.
    ///
    /// The music starts where it did. If the strand has been moved since, the music moves as far,
    /// though never to before zero, and the new start is recorded. Notes added, removed or changed
    /// don’t count as a move, even at its opening.
    ///
    /// - Parameter strandID:   The ID of the strand.
    /// - Parameter templates:  The template the strand was generated from, and those its recorded
    ///                         recipe and `options` mix in. May hold more.
    /// - Parameter options:    The recipe to generate with.
    /// - Parameter seed:       The seed for the random choices made during generation.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownStrandID(_:)`` if the strand isn’t in this work;
    ///             ``Work/Error/strandNotGenerated(_:)`` if it has no record;
    ///             ``Template/Error/templateNotFound(_:)`` if `templates` doesn’t hold a template
    ///             that’s needed; otherwise, a ``Template/Error`` describing the first invalid
    ///             option. The work is then unchanged.
    public mutating func regenerateStrand(_ strandID: StrandID,
                                          from templates: [Template],
                                          options: Template.AnyGenerationOptions,
                                          seed: UInt64) throws {
        try ensureUnlocked()

        let record = try _strandGeneration(for: strandID)
        let recorded = try Self._generateWork(from: record,
                                              templates: templates)

        let template = try Self._template(record.template.templateID,
                                          among: templates)

        let generated = try template.generateWork(name: "",
                                                  partName: "",
                                                  options: options,
                                                  seed: seed,
                                                  mixingWith: templates)

        var edited = self

        let start = try edited._replaceNotes(of: strandID,
                                             with: generated,
                                             recorded: recorded,
                                             start: record.start,
                                             in: content.body)

        edited._record(StrandGeneration(strandID: strandID,
                                        template: Template.OtherTemplate(template),
                                        options: options,
                                        seed: seed,
                                        start: start))

        self = edited
    }

    /// Returns how a strand was generated, or `nil` if it wasn’t, or isn’t in this work.
    ///
    /// - Parameter strandID:   The ID of the strand.
    ///
    /// - Returns:  The strand’s record in ``strandGenerations``.
    public func strandGeneration(for strandID: StrandID) -> StrandGeneration? {
        strandGenerations.first { $0.strandID == strandID }
    }

    /// Returns a Boolean value indicating whether a strand still has just the notes it was
    /// generated with, though perhaps moved together: whether nothing done to its notes since would
    /// be lost by generating it again.
    ///
    /// A template’s chains never change, so this generates the strand from its record and compares
    /// the notes: their attacks, durations, pitches, extras and ornamentation. A strand that has
    /// been transposed no longer matches, since generating it again would undo that.
    ///
    /// - Parameter strandID:   The ID of the strand.
    /// - Parameter templates:  The template the strand was generated from, and those its recorded
    ///                         recipe mixes in. May hold more.
    ///
    /// - Returns:  `true` if the strand’s notes match its record; otherwise, `false`.
    ///
    /// - Throws:   ``Work/Error/unknownStrandID(_:)`` if the strand isn’t in this work;
    ///             ``Work/Error/strandNotGenerated(_:)`` if it has no record;
    ///             ``Template/Error/templateNotFound(_:)`` if `templates` doesn’t hold a template
    ///             that’s needed.
    public func strandMatchesGeneration(_ strandID: StrandID,
                                        from templates: [Template]) throws -> Bool {
        let recorded = try Self._generateWork(from: _strandGeneration(for: strandID),
                                              templates: templates)

        return try Self._strandMatches(strandID,
                                       recorded,
                                       in: content.body)
    }

    // MARK: Internal Instance Methods

    //
    // Drops the records of strands not in this work, any after a strand's first, and any that no
    // longer suit the content, as when it's replaced by content of another kind.
    //
    internal mutating func removeOrphanedStrandGenerations() {
        guard !strandGenerations.isEmpty
        else { return }

        let (pitchNotation, timeBasis) = (pitchNotation, timeBasis)
        var strandIDs = Set(content.body.strandIDs)

        strandGenerations.removeAll { record in
            strandIDs.remove(record.strandID) == nil || !record.suits(timeBasis: timeBasis,
                                                                      pitchNotation: pitchNotation)
        }
    }

    // MARK: Private Type Methods

    //
    // The work that `record` describes, whose one strand has the notes its strand was given, at
    // zero.
    //
    private static func _generateWork(from record: StrandGeneration,
                                      templates: [Template]) throws -> Work {
        try _template(record.template.templateID, among: templates).generateWork(name: "",
                                                                                 partName: "",
                                                                                 options: record.options,
                                                                                 seed: record.seed,
                                                                                 mixingWith: templates)
    }

    //
    // The notes of `generated`, a work with one part and one strand, starting at `start`.
    //
    private static func _noteTable<T, P>(of part: Part<T, P>,
                                         startingAt start: T) throws(Error) -> NoteTable<T, P> {
        var noteTable = part.strands[0].noteTable

        guard let offset = T.zero.duration(to: start)
        else { return noteTable }

        do {
            try noteTable.move(by: offset)
        } catch {
            throw .transformFailure(kind: .move,
                                    partID: part.partID,
                                    detail: error.message)
        }

        return noteTable
    }

    private static func _strandMatches(_ strandID: StrandID,
                                       _ recorded: Work,
                                       in body: some Body) throws(Error) -> Bool {
        let location = try strandLocation(of: strandID, in: body)
        let noteTable = body.parts[location.part].strands[location.strand].noteTable
        let recordedTable = try matchingBody(recorded.content.body, to: body).parts[0].strands[0].noteTable

        guard noteTable.count == recordedTable.count
        else { return false }

        guard let offset = noteTable.movement(from: recordedTable)
        else { return true }

        return zip(noteTable, recordedTable).allSatisfy { note, recordedNote in
            note.attack == recordedNote.attack.moved(by: offset)
                && note.duration == recordedNote.duration
                && note.startPitch == recordedNote.startPitch
                && note.endPitch == recordedNote.endPitch
                && note.extras == recordedNote.extras
                && note.ornamentation == recordedNote.ornamentation
        }
    }

    private static func _template(_ templateID: TemplateID,
                                  among templates: [Template]) throws(Template.Error) -> Template {
        guard let template = templates.first(where: { $0.templateID == templateID })
        else { throw .templateNotFound(templateID) }

        return template
    }

    // MARK: Private Instance Methods

    //
    // Adds the one strand of `generated` to `body`, this work's content, and makes the result its
    // content.
    //
    private mutating func _addStrand<WorkBody: Body>(of generated: Work,
                                                     to destination: StrandDestination,
                                                     startingAt start: StrandGeneration.Start,
                                                     in body: WorkBody) throws(Error) -> StrandID {
        guard let start = start.time(as: WorkBody.TimeType.self)
        else { throw .timeBasisMismatch(expected: timeBasis) }

        var body = body
        let part = try Self.matchingBody(generated.content.body, to: body).parts[0]
        let noteTable = try Self._noteTable(of: part, startingAt: start)
        let strandID: StrandID

        switch destination {
        case let .newPart(name):
            let instrumentID = try _instrumentID(for: generated.defaultInstrument)

            //
            // An entry even for this work's default, so that the part keeps its instrument if the
            // default changes.
            //
            var instrumentTable = InstrumentTable<WorkBody.TimeType>()

            instrumentTable.insert(time: .zero,
                                   instrumentID: instrumentID)

            let newPart = Part(name: name,
                               noteTable: noteTable,
                               dynamicMap: part.dynamicMap,
                               instrumentTable: instrumentTable,
                               panMap: part.panMap)

            body.parts.append(newPart)
            strandID = newPart.strands[0].strandID

        case let .newStrand(name, partID):
            let index = try Self.partIndex(of: partID, in: body)
            let strand = Strand(name: name,
                                noteTable: noteTable)

            body.parts[index].strands.append(strand)
            strandID = strand.strandID
        }

        try editingContent { content throws(Error) in
            content.body = body
        }

        return strandID
    }

    //
    // The identity of an instrument equal to `instrument` here, or of a copy added to this work.
    //
    private mutating func _instrumentID(for instrument: Instrument) throws(Error) -> InstrumentID {
        if let equalID = instrumentID(equalTo: instrument) {
            return equalID
        }

        return try addInstrument(instrument)
    }

    private mutating func _record(_ record: StrandGeneration) {
        if let index = strandGenerations.firstIndex(where: { $0.strandID == record.strandID }) {
            strandGenerations[index] = record
        } else {
            strandGenerations.append(record)
        }
    }

    //
    // Replaces the notes of the strand in `body`, this work's content, with those of `generated`,
    // starting at `start` — moved as far as the strand's notes have been from those of `recorded`
    // there.  Returns the start used.
    //
    private mutating func _replaceNotes<WorkBody: Body>(of strandID: StrandID,
                                                        with generated: Work,
                                                        recorded: Work,
                                                        start: StrandGeneration.Start,
                                                        in body: WorkBody) throws(Error) -> StrandGeneration.Start {
        guard var newStart = start.time(as: WorkBody.TimeType.self)
        else { throw .timeBasisMismatch(expected: timeBasis) }

        var body = body
        let location = try Self.strandLocation(of: strandID, in: body)
        let recordedPart = try Self.matchingBody(recorded.content.body, to: body).parts[0]
        let recordedTable = try Self._noteTable(of: recordedPart, startingAt: newStart)

        if let offset = body.parts[location.part].strands[location.strand].noteTable.movement(from: recordedTable) {
            newStart = newStart.moved(by: offset) ?? .zero
        }

        let part = try Self.matchingBody(generated.content.body, to: body).parts[0]

        body.parts[location.part].strands[location.strand].noteTable = try Self._noteTable(of: part, startingAt: newStart)

        try editingContent { content throws(Error) in
            content.body = body
        }

        return StrandGeneration.Start(newStart) ?? start
    }

    private func _strandGeneration(for strandID: StrandID) throws(Error) -> StrandGeneration {
        _ = try Self.strandLocation(of: strandID, in: content.body)

        guard let record = strandGeneration(for: strandID)
        else { throw .strandNotGenerated(strandID) }

        return record
    }
}
