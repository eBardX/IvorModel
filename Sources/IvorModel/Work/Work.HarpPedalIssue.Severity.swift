// © 2026 John Gary Pusey (see LICENSE.md)

extension Work.HarpPedalIssue {

    // MARK: Public Nested Types

    /// How serious a ``Work/HarpPedalIssue`` is.
    public enum Severity {

        /// A harpist can’t play the part as it stands.
        case error

        /// A harpist could play the part, but would find it hard or noisy.
        case warning
    }
}

// MARK: - Hashable

extension Work.HarpPedalIssue.Severity: Hashable {
}

// MARK: - Sendable

extension Work.HarpPedalIssue.Severity: Sendable {
}
