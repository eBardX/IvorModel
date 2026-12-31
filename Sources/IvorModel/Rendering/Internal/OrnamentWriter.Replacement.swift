// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiNumbers

extension OrnamentWriter {

    // MARK: Internal Nested Types

    //
    // The notes that stand for one written note once its ornaments are written out, in the work's
    // own numbers. There are none if ornaments leave the note no time to sound.
    //
    internal struct Replacement {

        // MARK: Internal Instance Properties

        internal let notes: [Note]
        internal let source: Renderer<TimeType, PitchType>.Source
    }
}
