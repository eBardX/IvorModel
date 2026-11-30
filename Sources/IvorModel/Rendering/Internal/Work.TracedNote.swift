// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Internal Nested Types

    //
    // One rendered note, in rendered time, with the strand it sounds in and the written note it
    // came from (see `Work.TracedRendering`).
    //
    internal struct TracedNote<TimeType: TimeProtocol, PitchType: PitchProtocol> {

        // MARK: Internal Instance Properties

        internal let note: NoteTable<TimeType, PitchType>.Note
        internal let sourceNoteID: NoteID
        internal let strandID: StrandID
    }
}

// MARK: - Sendable

extension Work.TracedNote: Sendable {
}
