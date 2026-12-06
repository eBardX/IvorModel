// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import XestiTools

extension HarpMuffleTable {

    // MARK: Public Nested Types

    /// A snapshot of an entry in a ``HarpMuffleTable``.
    ///
    /// There is deliberately no public initializer. Values of this type come only from a
    /// ``HarpMuffleTable``, so the ``entryID`` of one identifies an entry in that table — until
    /// that entry is removed — and can be passed back to methods such as
    /// ``HarpMuffleTable/remove(entryID:)``.
    public struct Entry {

        // MARK: Public Instance Properties

        /// The stable identity of the entry.
        public let entryID: EntryID

        /// The extra data attached to the entry, if any.
        public let extras: Extras?

        /// The muffle.
        public let muffle: HarpMuffle

        /// The time of the muffle.
        public let time: TimeType

        // MARK: Internal Initializers

        internal init(_ entry: StoredEntry) {
            self.entryID = entry.entryID
            self.extras = entry.extras
            self.muffle = entry.muffle
            self.time = entry.time
        }
    }
}

// MARK: - Equatable

extension HarpMuffleTable.Entry: Equatable {
}

// MARK: - Sendable

extension HarpMuffleTable.Entry: Sendable {
}
