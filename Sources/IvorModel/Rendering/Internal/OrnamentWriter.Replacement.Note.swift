// © 2026 John Gary Pusey (see LICENSE.md)

extension OrnamentWriter.Replacement {

    // MARK: Internal Nested Types

    internal struct Note {

        // MARK: Internal Instance Properties

        internal let isMainPitch: Bool
        internal let rendered: Renderer<TimeType, PitchType>.Note

        internal var noteID: NoteID
        internal var ornamentation: NoteTable<TimeType, PitchType>.Ornamentation?
    }
}
