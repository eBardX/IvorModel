// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Internal Nested Types

    //
    // A rendering (see `Work.rendered(options:)`) with each rendered note traced back to the
    // written note it came from: for checks that must hear what sounds, such as ornament pitches
    // and fermata holds, but report at what's written, such as the harp pedal checks.
    //
    // The rendered work keeps every part's tables, retimed as its notes are (a lead-in and the
    // fermata holds move them too), and, in a score-time work, the tempo map the holds may have
    // slowed.
    //
    internal struct TracedRendering {

        // MARK: Internal Instance Properties

        internal let rendering: Rendering

        //
        // The written note each rendered note came from, by the rendered note's ID. A main
        // note's pieces, its ornament's partner notes and its grace notes all come from the main
        // note. Each tone of a rolled chord is a written note of its own, so it comes from itself.
        //
        internal let sourceNoteIDs: [NoteID: NoteID]
    }
}

// MARK: -

extension Work.TracedRendering {

    // MARK: Internal Instance Methods

    //
    // The rendered notes of one part, strand by strand in score order, each in time order, with
    // the written note each came from; `nil` if the rendered work has no such part of that type.
    //
    internal func tracedNotes<TimeType: TimeProtocol,
                              PitchType: PitchProtocol>(partID: PartID,
                                                        as type: Part<TimeType, PitchType>.Type) -> [Work.TracedNote<TimeType, PitchType>]? {
        guard let part = rendering.work.part(partID, as: type)
        else { return nil }

        return part.strands.flatMap { strand in
            strand.noteTable.compactMap { note in
                sourceNoteIDs[note.noteID].map {
                    Work.TracedNote(note: note,
                                    sourceNoteID: $0,
                                    strandID: strand.strandID)
                }
            }
        }
    }
}

// MARK: - Sendable

extension Work.TracedRendering: Sendable {
}
