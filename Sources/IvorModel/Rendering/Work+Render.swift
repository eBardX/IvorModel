// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Public Instance Methods

    /// Returns this work with every note’s ornamentation turned into the plain notes that
    /// sound, and its fermatas and caesuras turned into time.
    ///
    /// Grace figures, trills, mordents, tremolos and arpeggios each become notes, played as each
    /// one’s execution says, else as its part’s and then its work’s interpretation rules say,
    /// else by the built-in ``RenderingDefaults``. Grace notes before the first beat, or a chord
    /// rolled into it, would start before time zero, so everything then moves later by a
    /// ``Rendering/LeadIn``: in a score-time work the pickup grows by that much, or one is created
    /// (a pickup reaching a full bar adds a bar).
    ///
    /// Then each fermata — on a note, over a span in a mark — holds every part: the holds
    /// of all parts starting at one moment become the longest of them, as do the pauses (after a
    /// fermata, or at a caesura) at one moment. A hold comes from the fermata’s execution, else
    /// the rules for its shape, else the built-in stretch for its shape; a fermata that isn’t
    /// played holds nothing. `options.fermataMode` says how the holds become time (see
    /// ``RenderingOptions/FermataMode``); a wall work, which has no tempo map, inserts it. The
    /// fermatas and caesuras are then removed; ``Rendering/fermataTimes`` keeps where each
    /// fermata now starts. Last, with `options.letsHarpStringsRing`, harp parts’ notes ring on
    /// (see ``RenderingOptions/letsHarpStringsRing``). With `options.rollsHarpChords`, harp parts’
    /// chords with no arpeggio sign are lightly rolled, along with those that have one (see
    /// ``RenderingOptions/rollsHarpChords``). With `options.soundsHarpHarmonics`, their harmonics
    /// sound an octave higher than written (see ``RenderingOptions/soundsHarpHarmonics``).
    ///
    /// The result is the same kind of content, keeps everything else — maps, pedals, tables,
    /// rules — and is unlocked.
    ///
    /// - Parameter options:    How to render. Defaults to the default options.
    ///
    /// - Returns:  The rendered work, with its lead-in.
    ///
    /// - Throws:   A ``Work/Error`` if the lead-in can’t be applied.
    public func rendered(options: RenderingOptions = RenderingOptions()) throws(Error) -> Rendering {
        try tracedRendering(options: options).rendering
    }

    // MARK: Internal Instance Methods

    //
    // Moves everything in this work later by `leadIn` (in the work's own numbers), so the
    // rendered notes, placed after it, start at or after time zero. Returns `nil`, and moves nothing,
    // if there's no lead-in, or it rounds to nothing, which it can in wall time.
    //
    @discardableResult
    internal mutating func moveLater<TimeType: RenderableTime>(by leadIn: Number,
                                                               of type: TimeType.Type) throws(Error) -> Rendering.LeadIn? {
        guard leadIn > 0
        else { return nil }

        if TimeType.self == ScoreTime.self,
           let duration = ScoreDuration(numberValue: leadIn),
           !duration.isZero {
            try move(by: DirectedDuration(duration: duration,
                                          direction: .forward))

            return .score(duration)
        }

        if TimeType.self == WallTime.self,
           let duration = WallDuration(numberValue: leadIn),
           !duration.isZero {
            try move(by: DirectedDuration(duration: duration,
                                          direction: .forward))

            return .wall(duration)
        }

        return nil
    }

    //
    // Renders this work as `rendered(options:)` does, and traces each rendered note back to the
    // written note it came from.
    //
    internal func tracedRendering(options: RenderingOptions = RenderingOptions()) throws(Error) -> TracedRendering {
        var work = self

        work.isLocked = false

        return try content.visitRenderable(TracedRenderingVisitor(options: options,
                                                                  work: work))
    }

    // MARK: Fileprivate Instance Methods

    fileprivate func _rendered<TimeType: RenderableTime,
                               PitchType: RenderablePitch>(_ parts: [Part<TimeType, PitchType>],
                                                           clock: RenderingClock,
                                                           options: RenderingOptions) throws(Error) -> TracedRendering {
        let output = Renderer(parts: parts,
                              workRules: interpretationRules,
                              clock: clock,
                              harpNoteIDs: options.rollsHarpChords ? harpNoteIDs(in: parts) : []).render()
        var work = self
        let leadIn = try work.moveLater(by: output.leadIn,
                                        of: TimeType.self)
        let offset = leadIn == nil ? 0 : output.leadIn
        var sourceNoteIDs: [NoteID: NoteID] = [:]

        for (index, part) in parts.enumerated() {
            try work.modifyPart(part.partID, as: Part<TimeType, PitchType>.self) { part in
                for strand in part.strands.indices {
                    let traced = Self._noteTable(output.notes[index][strand],
                                                 offset: offset)

                    part.strands[strand].noteTable = traced.table
                    sourceNoteIDs.merge(traced.sourceNoteIDs) { first, _ in first }
                }

                for (time, mark) in output.fermataMarks[index] {
                    if let time = TimeType(number: time + offset) {
                        part.markTable.insert(time: time,
                                              mark: mark)
                    }
                }
            }
        }

        let timeline = work.applyingTimeline(mode: options.fermataMode)
        var rendered = timeline.work

        if options.letsHarpStringsRing {
            try rendered.letHarpStringsRing(soundsHarmonics: options.soundsHarpHarmonics)
        }

        //
        // Last, since the strings that ring are the written pitches'.
        //
        if options.soundsHarpHarmonics {
            try rendered.soundHarpHarmonics()
        }

        return TracedRendering(rendering: Rendering(work: rendered,
                                                    leadIn: leadIn,
                                                    fermataTimes: timeline.fermataTimes),
                               sourceNoteIDs: sourceNoteIDs)
    }

    // MARK: Private Type Methods

    //
    // The rendered notes as a note table, each moved later by `offset`, and the written note each
    // one came from, by its new ID. A note that rounds to no length (possible in wall time, which
    // counts whole microseconds) is left out.
    //
    private static func _noteTable<TimeType: RenderableTime,
                                   PitchType: RenderablePitch>(_ notes: [Renderer<TimeType, PitchType>.Note],
                                                               offset: Number) -> (table: NoteTable<TimeType, PitchType>,
                                                                                   sourceNoteIDs: [NoteID: NoteID]) {
        var sourceNoteIDs: [NoteID: NoteID] = [:]
        var stored: [NoteTable<TimeType, PitchType>.StoredNote] = []

        for note in notes {
            guard let attack = TimeType(number: note.start + offset),
                  let release = TimeType(number: note.end + offset),
                  let span = attack.duration(to: release),
                  span.direction == .forward,
                  !span.duration.isZero
            else { continue }

            let noteID = NoteID()

            sourceNoteIDs[noteID] = note.sourceID

            stored.append(NoteTable<TimeType, PitchType>.StoredNote(noteID: noteID,
                                                                    attack: attack,
                                                                    duration: span.duration,
                                                                    startPitch: note.startPitch,
                                                                    endPitch: note.endPitch,
                                                                    extras: note.extras,
                                                                    ornamentation: nil))
        }

        return (NoteTable(notes: stored.sorted()), sourceNoteIDs)
    }
}

// MARK: - Private Types

private struct TracedRenderingVisitor {

    // MARK: Fileprivate Instance Properties

    fileprivate let options: RenderingOptions
    fileprivate let work: Work
}

// MARK: - RenderableContentVisitor

extension TracedRenderingVisitor: Work.RenderableContentVisitor {

    // MARK: Fileprivate Instance Methods

    //
    // Called only through its protocol, which swiftformat can’t see.
    //
    // swiftformat:disable:next unusedPrivateDeclarations
    fileprivate func visit(_ parts: [Part<some RenderableTime, some RenderablePitch>],
                           clock: RenderingClock) throws(Work.Error) -> Work.TracedRendering {
        try work._rendered(parts,
                           clock: clock,
                           options: options)
    }
}
