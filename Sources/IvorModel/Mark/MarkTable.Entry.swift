// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiTools

extension MarkTable {

    // MARK: Public Nested Types

    /// A snapshot of an entry in a ``MarkTable``.
    ///
    /// There is deliberately no public initializer. Values of this type come only from a
    /// ``MarkTable``, so the ``entryID`` of one identifies an entry in that table — until that
    /// entry is removed — and can be passed back to methods such as
    /// ``MarkTable/remove(entryID:)``.
    public struct Entry {

        // MARK: Public Instance Properties

        /// The stable identity of the entry.
        public let entryID: EntryID

        /// The extra data attached to the entry, if any.
        public let extras: Extras?

        /// The mark.
        public let mark: Mark<TimeType>

        /// The time of the mark: a caesura’s moment, or the start of a fermata’s span.
        public let time: TimeType

        // MARK: Internal Initializers

        internal init(_ entry: StoredEntry) {
            self.entryID = entry.entryID
            self.extras = entry.extras
            self.mark = entry.mark
            self.time = entry.time
        }
    }
}

// MARK: - Equatable

extension MarkTable.Entry: Equatable {
}

// MARK: - Sendable

extension MarkTable.Entry: Sendable {
}
