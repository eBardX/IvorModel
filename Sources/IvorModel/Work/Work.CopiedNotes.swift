// © 2026 John Gary Pusey (see LICENSE.md)

extension Work {

    // MARK: Public Nested Types

    /// What copying notes into new parts or strands made: the copies, and the parts and strands
    /// that hold them.
    public struct CopiedNotes {

        // MARK: Public Instance Properties

        /// The ID of each copy, by the ID of the note it copies.
        public internal(set) var noteIDs: [NoteID: NoteID] = [:]

        /// The IDs of the new parts, in score order. Empty if the notes went into new strands of
        /// a part already there.
        public internal(set) var partIDs: [PartID] = []

        /// The IDs of the new strands, those of new parts included, in score order.
        public internal(set) var strandIDs: [StrandID] = []
    }
}

// MARK: - Equatable

extension Work.CopiedNotes: Equatable {
}

// MARK: - Sendable

extension Work.CopiedNotes: Sendable {
}
