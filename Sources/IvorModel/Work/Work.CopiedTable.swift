// © 2026 John Gary Pusey (see LICENSE.md)

extension Work {

    // MARK: Public Nested Types

    /// One of the tables that belong to a whole work, and that can be copied from one work to
    /// another for the time some notes span.
    public enum CopiedTable {
        /// The key table.
        case key

        /// The meter table, which only a score-time work has.
        case meter

        /// The tempo map, which only a score-time work has.
        case tempo
    }
}

// MARK: - CaseIterable

extension Work.CopiedTable: CaseIterable {
}

// MARK: - Equatable

extension Work.CopiedTable: Equatable {
}

// MARK: - Hashable

extension Work.CopiedTable: Hashable {
}

// MARK: - Sendable

extension Work.CopiedTable: Sendable {
}
