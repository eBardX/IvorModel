// © 2026 John Gary Pusey (see LICENSE.md)

extension Work.PlayabilityIssue {

    // MARK: Public Nested Types

    /// Which side of a range a note goes out of.
    public enum Side {

        /// The note sounds above the range, or in a gap between two of its spans, nearer the
        /// span below.
        case above

        /// The note sounds below the range, or in a gap between two of its spans, nearer the
        /// span above.
        case below
    }
}

// MARK: - Hashable

extension Work.PlayabilityIssue.Side: Hashable {
}

// MARK: - Sendable

extension Work.PlayabilityIssue.Side: Sendable {
}
