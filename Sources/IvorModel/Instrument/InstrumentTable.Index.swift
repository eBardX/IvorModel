// © 2026 John Gary Pusey (see LICENSE.md)

extension InstrumentTable {

    // MARK: Public Nested Types

    /// A position of an entry in an ``InstrumentTable``.
    ///
    /// Opaque rather than a plain `Int`, so that an integer literal such as `instrumentTable[1]`
    /// still means the time passed to ``InstrumentTable/subscript(_:)-(TimeType)``, never a
    /// position. Like an array index, a position is valid only until the instrument table is next
    /// modified; to keep addressing an entry across edits, use its
    /// ``InstrumentTable/Entry/entryID``.
    public struct Index {

        // MARK: Internal Initializers

        internal init(_ offset: Int) {
            self.offset = offset
        }

        // MARK: Internal Instance Properties

        internal let offset: Int
    }
}

// MARK: - Comparable

extension InstrumentTable.Index: Comparable {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether the left position precedes the right.
    ///
    /// - Parameter lhs:    The left-hand position.
    /// - Parameter rhs:    The right-hand position.
    ///
    /// - Returns:  `true` if `lhs` comes before `rhs`.
    public static func < (lhs: Self,
                          rhs: Self) -> Bool {
        lhs.offset < rhs.offset
    }
}

// MARK: - Hashable

extension InstrumentTable.Index: Hashable {
}

// MARK: - Sendable

extension InstrumentTable.Index: Sendable {
}
