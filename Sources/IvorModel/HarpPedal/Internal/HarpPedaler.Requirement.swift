// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

extension HarpPedaler {

    // MARK: Internal Nested Types

    //
    // What a written note needs of the pedals: each letter's position, from `time` on.
    //
    internal struct Requirement {

        // MARK: Internal Instance Properties

        internal let noteID: NoteID
        internal let positions: [Pitch.Letter: HarpPedals.Position]
        internal let time: TimeType
    }
}
