// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTuning

extension HarpPedaler {

    // MARK: Internal Nested Types

    //
    // Notes to respell together: those, one after another, that need one letter's pedal in one
    // position, or a single note no setting can play.
    //
    internal struct Run {

        // MARK: Internal Instance Properties

        internal let pitchClass: PitchClass
        internal let time: TimeType

        internal var noteIDs: [NoteID]
    }
}
