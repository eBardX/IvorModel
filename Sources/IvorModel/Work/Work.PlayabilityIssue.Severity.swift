// © 2026 John Gary Pusey (see LICENSE.md)

extension Work.PlayabilityIssue {

    // MARK: Public Nested Types

    /// How serious a ``Work/PlayabilityIssue`` is.
    ///
    /// Severities compare by seriousness: `notice < warning < error`.
    public enum Severity {

        /// The instrument can’t play the note.
        case error

        /// Something worth a look that may well be intended.
        case notice

        /// The instrument can play the note, but the part’s players can’t be expected to.
        case warning
    }
}

// MARK: -

extension Work.PlayabilityIssue.Severity {

    // MARK: Private Instance Properties

    private var rank: Int {
        switch self {
        case .error:
            2

        case .notice:
            0

        case .warning:
            1
        }
    }
}

// MARK: - Comparable

extension Work.PlayabilityIssue.Severity: Comparable {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether the first severity is less serious than the
    /// second.
    ///
    /// - Parameter lhs:    The left-hand severity.
    /// - Parameter rhs:    The right-hand severity.
    ///
    /// - Returns:  `true` if `lhs` is less serious than `rhs`.
    public static func < (lhs: Self,
                          rhs: Self) -> Bool {
        lhs.rank < rhs.rank
    }
}

// MARK: - Hashable

extension Work.PlayabilityIssue.Severity: Hashable {
}

// MARK: - Sendable

extension Work.PlayabilityIssue.Severity: Sendable {
}
