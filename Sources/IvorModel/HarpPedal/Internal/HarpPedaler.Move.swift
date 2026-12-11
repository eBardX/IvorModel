// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

extension HarpPedaler {

    // MARK: Internal Nested Types

    //
    // One pedal move: a letter to a new position, at a candidate (by index) after `lower` (or at
    // it, when `isLowerInclusive`) and at or before `upper`, where the affected note's
    // requirement starts.
    //
    internal struct Move {

        // MARK: Internal Instance Properties

        internal let isLowerInclusive: Bool
        internal let letter: Pitch.Letter
        internal let lower: TimeType
        internal let position: HarpPedals.Position
        internal let upper: TimeType
    }
}
