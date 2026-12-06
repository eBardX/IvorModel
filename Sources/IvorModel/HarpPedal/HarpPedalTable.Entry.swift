// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import XestiTools

extension HarpPedalTable {

    // MARK: Public Nested Types

    /// A snapshot of an entry in a ``HarpPedalTable``.
    ///
    /// There is deliberately no public initializer. Values of this type come only from a
    /// ``HarpPedalTable``, so the ``entryID`` of one identifies an entry in that table — until
    /// that entry is removed — and can be passed back to methods such as
    /// ``HarpPedalTable/remove(entryID:)``.
    public struct Entry {

        // MARK: Public Instance Properties

        /// The stable identity of the entry.
        public let entryID: EntryID

        /// The extra data attached to the entry, if any.
        public let extras: Extras?

        /// The full pedal setting the entry puts in force.
        public let pedals: HarpPedals

        /// The time at which the setting takes effect.
        public let time: TimeType

        // MARK: Internal Initializers

        internal init(_ entry: StoredEntry) {
            self.entryID = entry.entryID
            self.extras = entry.extras
            self.pedals = entry.pedals
            self.time = entry.time
        }
    }
}

// MARK: - Equatable

extension HarpPedalTable.Entry: Equatable {
}

// MARK: - Sendable

extension HarpPedalTable.Entry: Sendable {
}
