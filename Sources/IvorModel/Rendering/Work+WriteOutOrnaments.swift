// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Replaces the ornaments of some notes with the plain notes that sound the same.
    ///
    /// Trills, mordents, tremolos, grace figures and rolled chords are written out, exactly as
    /// ``rendered(options:)`` plays them now, by their executions and the interpretation rules. The
    /// first note on the written pitch keeps the note’s ID, extras are shared out as in
    /// rendering, and the others are new notes in the same strand.
    ///
    /// The work goes on sounding the same, which can take more than the notes given:
    ///
    /// - A whole roll is written out, and so are the grace figures that share out the time around
    ///   the same moment, or that a written-out note would come between.
    /// - Notes that a written-out figure takes its time from get shorter, or start later. A note
    ///   left no time to sound is removed.
    /// - A grace figure or roll that stays, but whose neighbors changed, gets its time said outright.
    /// - A fermata on a note that changes becomes a fermata mark (see ``Mark/fermata(_:span:)``) over
    ///   the note’s written span, since how long it holds depends on that.
    /// - If a grace note would start before time zero, the whole work moves later to make room, as
    ///   ``move(by:applyTo:alsoCarry:scope:)-(DirectedDuration<ScoreDuration>,_,_,_)`` does. In score
    ///   time the pickup grows by that much.
    ///
    /// The one difference is in a harp part, whose chords with no arpeggio sign can be lightly rolled
    /// in rendering: a grace chord written out is such a chord.
    ///
    /// - Parameter noteIDs:    The IDs of the notes whose ornaments to write out, wherever they are in
    ///                         this work. Those with none, or only a fermata, are left alone.
    ///
    /// - Returns:  The IDs of the notes that now stand for the given ones, among them those left
    ///             alone.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` if an ID isn’t in this work; otherwise, a
    ///             ``Work/Error`` if the work can’t move later to make room.
    @discardableResult
    public mutating func writeOutOrnaments(of noteIDs: Set<NoteID>) throws(Error) -> Set<NoteID> {
        try ensureUnlocked()

        func check(_ body: some Body) throws(Error) {
            _ = try Self.noteLocations(of: noteIDs, in: body)
        }

        try check(content.body)

        let result = try content.visitRenderable(OrnamentWritingVisitor(noteIDs: noteIDs,
                                                                        work: self))

        self = result.work

        return result.noteIDs
    }
}

// MARK: - Private Types

//
// Says outright the time of each grace figure and roll that stays, where the notes written out
// around it would otherwise change it.
//
private struct OrnamentTimeKeeper<OldTime: RenderableTime, OldPitch: RenderablePitch> {

    // MARK: Fileprivate Instance Properties

    fileprivate let original: Renderer<OldTime, OldPitch>
    fileprivate let replacements: [OrnamentWriter<OldTime, OldPitch>.Replacement]
    fileprivate let work: Work

    // MARK: Private Type Aliases

    private typealias Change = (strand: Int, noteID: NoteID, ornamentation: Notes.Ornamentation)
    private typealias Notes = NoteTable<OldTime, OldPitch>
}

// MARK: -

extension OrnamentTimeKeeper {

    // MARK: Private Instance Methods

    private func _isSame(_ lhs: Renderer<OldTime, OldPitch>.GracePlan?,
                         _ rhs: Renderer<OldTime, OldPitch>.GracePlan?) -> Bool {
        lhs?.inside == rhs?.inside && lhs?.outside == rhs?.outside && lhs?.lengths == rhs?.lengths
    }

    //
    // The ornamentations to change, by part.
    //
    private func _ornamentations(in renderer: Renderer<OldTime, OldPitch>) -> [Int: [Change]] {
        var oldIndices: [NoteID: Int] = [:]

        for (index, source) in original.sources.enumerated() {
            oldIndices[source.noteID] = index
        }

        for replacement in replacements {
            for note in replacement.notes {
                oldIndices[note.noteID] = oldIndices[replacement.source.noteID]
            }
        }

        let spreads = _spreads(in: renderer, oldIndices: oldIndices)
        var result: [Int: [Change]] = [:]

        for (index, source) in renderer.sources.enumerated() {
            guard let ornamentation = source.ornamentation,
                  let oldIndex = oldIndices[source.noteID]
            else { continue }

            func figure(_ figure: Notes.GraceFigure?,
                        isBefore: Bool) -> Notes.GraceFigure? {
                guard figure != nil,
                      !_isSame(original.gracePlan(of: oldIndex, isBefore: isBefore),
                               renderer.gracePlan(of: index, isBefore: isBefore))
                else { return figure }

                return original.resolvedGraceFigure(of: oldIndex,
                                                    isBefore: isBefore,
                                                    asDurations: true) ?? figure
            }

            var arpeggio = ornamentation.arpeggio

            if let value = arpeggio,
               let spread = spreads[index] {
                arpeggio = Notes.Arpeggio(group: value.group,
                                          direction: value.direction,
                                          execution: Notes.ArpeggioExecution(spread: .perTone(spread),
                                                                             anchor: value.execution?.anchor))
            }

            let kept = Notes.Ornamentation(graceBefore: figure(ornamentation.graceBefore, isBefore: true),
                                           graceAfter: figure(ornamentation.graceAfter, isBefore: false),
                                           ornament: ornamentation.ornament,
                                           arpeggio: arpeggio,
                                           fermata: ornamentation.fermata)

            if kept != ornamentation {
                result[source.part, default: []].append((source.strand, source.noteID, kept))
            }
        }

        return result
    }

    //
    // The spread each tone of a roll had, for the rolls whose spread would change.
    //
    private func _spreads(in renderer: Renderer<OldTime, OldPitch>,
                          oldIndices: [NoteID: Int]) -> [Int: PositiveDuration<OldTime.DurationType>] {
        var spreads: [Int: PositiveDuration<OldTime.DurationType>] = [:]

        for tones in renderer.rolls().values {
            guard let old = original.rollSpread(of: tones.compactMap { oldIndices[renderer.sources[$0].noteID] }),
                  old != renderer.rollSpread(of: tones),
                  let spread = OldTime.duration(fromNumber: old).flatMap(PositiveDuration.init)
            else { continue }

            for tone in tones {
                spreads[tone] = spread
            }
        }

        return spreads
    }
}

// MARK: - RenderableContentVisitor

extension OrnamentTimeKeeper: Work.RenderableContentVisitor {

    // MARK: Fileprivate Instance Methods

    //
    // Called only through its protocol, which swiftformat can’t see.
    //
    // swiftformat:disable:next unusedPrivateDeclarations
    fileprivate func visit(_ parts: [Part<some RenderableTime, some RenderablePitch>],
                           clock: RenderingClock) throws(Work.Error) -> Work {
        //
        // The same content, so the same types.
        //
        guard let parts = parts as? [Part<OldTime, OldPitch>]
        else { return work }

        let ornamentations = _ornamentations(in: Renderer(parts: parts,
                                                          workRules: work.interpretationRules,
                                                          clock: clock))
        var result = work

        for (partIndex, part) in parts.enumerated() {
            guard let changed = ornamentations[partIndex]
            else { continue }

            try result.modifyPart(part.partID, as: Part<OldTime, OldPitch>.self) { part in
                for (strand, noteID, ornamentation) in changed {
                    _ = try? part.strands[strand].noteTable.updateOrnamentation(noteID: noteID,
                                                                                ornamentation: ornamentation)
                }
            }
        }

        return result
    }
}

// MARK: - Private Types

private struct OrnamentWritingVisitor {

    // MARK: Fileprivate Instance Properties

    fileprivate let noteIDs: Set<NoteID>
    fileprivate let work: Work
}

// MARK: -

extension OrnamentWritingVisitor {

    // MARK: Private Type Methods

    //
    // Puts what stands for each changed note in its place, `offset` later, and returns the IDs of
    // those notes by the ID of the note they stand for. A note with nothing to stand for it is left
    // for the caller to remove. A note that rounds to no length, possible in wall time, is left out.
    //
    private static func _replace<TimeType: RenderableTime,
                                 PitchType: RenderablePitch>(_ replacements: [OrnamentWriter<TimeType, PitchType>.Replacement],
                                                             in part: inout Part<TimeType, PitchType>,
                                                             offset: Number) -> [NoteID: Set<NoteID>] {
        typealias Notes = NoteTable<TimeType, PitchType>

        var standing: [NoteID: Set<NoteID>] = [:]

        for (strandIndex, changed) in Dictionary(grouping: replacements, by: \.source.strand) {
            var stored: [Notes.StoredNote] = []

            for replacement in changed {
                let source = replacement.source

                for note in replacement.notes {
                    guard let attack = TimeType(number: note.rendered.start + offset),
                          let release = TimeType(number: note.rendered.end + offset),
                          let span = attack.duration(to: release),
                          span.direction == .forward,
                          !span.duration.isZero
                    else { continue }

                    let extras = note.rendered.extras?.removing(.ornamentNote)

                    standing[source.noteID, default: []].insert(note.noteID)
                    stored.append(Notes.StoredNote(noteID: note.noteID,
                                                   attack: attack,
                                                   duration: span.duration,
                                                   startPitch: note.rendered.startPitch,
                                                   endPitch: note.rendered.endPitch,
                                                   extras: extras.flatMap { $0.isEmpty ? nil : $0 },
                                                   ornamentation: note.ornamentation))
                }

                if let fermata = source.ornamentation?.fermata,
                   let time = TimeType(number: source.attack + offset),
                   let span = TimeType.duration(fromNumber: source.duration).flatMap(PositiveDuration.init) {
                    part.markTable.insert(time: time,
                                          mark: .fermata(fermata, span: span))
                }
            }

            let replaced = Set(standing.keys)
            let kept = part.strands[strandIndex].noteTable.notes.filter { !replaced.contains($0.noteID) }

            part.strands[strandIndex].noteTable = Notes(notes: (kept + stored).sorted())
        }

        return standing
    }
}

// MARK: - RenderableContentVisitor

extension OrnamentWritingVisitor: Work.RenderableContentVisitor {

    // MARK: Fileprivate Instance Methods

    //
    // Called only through its protocol, which swiftformat can’t see.
    //
    // swiftformat:disable:next unusedPrivateDeclarations
    fileprivate func visit<TimeType: RenderableTime,
                           PitchType: RenderablePitch>(_ parts: [Part<TimeType, PitchType>],
                                                       clock: RenderingClock) throws(Work.Error) -> (work: Work, noteIDs: Set<NoteID>) {
        let renderer = Renderer(parts: parts,
                                workRules: work.interpretationRules,
                                clock: clock)
        let replacements = OrnamentWriter(renderer: renderer,
                                          noteIDs: noteIDs).replacements()

        guard !replacements.isEmpty
        else { return (work, noteIDs) }

        let earliest = replacements.lazy.flatMap(\.notes).map(\.rendered.start).min() ?? 0
        var result = work
        let leadIn = try result.moveLater(by: -earliest,
                                          of: TimeType.self) == nil ? 0 : -earliest

        var newNoteIDs = noteIDs
        var silentNoteIDs: Set<NoteID> = []

        for (partIndex, part) in parts.enumerated() {
            let changed = replacements.filter { $0.source.part == partIndex }

            guard !changed.isEmpty
            else { continue }

            let standing = try result.modifyPart(part.partID, as: Part<TimeType, PitchType>.self) { part in
                Self._replace(changed,
                              in: &part,
                              offset: leadIn)
            }

            for replacement in changed {
                let noteID = replacement.source.noteID
                let standing = standing?[noteID] ?? []

                if standing.isEmpty {
                    silentNoteIDs.insert(noteID)
                    newNoteIDs.remove(noteID)
                } else if noteIDs.contains(noteID) {
                    newNoteIDs.formUnion(standing)
                }
            }
        }

        //
        // Last, so that a slur with an end on one of them is dropped whole.
        //
        if !silentNoteIDs.isEmpty {
            try result.removeNotes(silentNoteIDs)
        }

        result = try result.content.visitRenderable(OrnamentTimeKeeper(original: renderer,
                                                                       replacements: replacements,
                                                                       work: result))

        return (result, newNoteIDs)
    }
}
