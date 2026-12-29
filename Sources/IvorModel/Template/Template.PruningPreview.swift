// © 2026 John Gary Pusey (see LICENSE.md)

extension Template {

    // MARK: Public Nested Types

    /// What pruning a template would remove (see
    /// ``Template/pruningPreview(minimumCount:lowestOrder:)``).
    public struct PruningPreview {

        // MARK: Public Instance Properties

        /// The transitions at each order that has any, lowest order first, over all of the
        /// template’s chains.
        public let orderCounts: [OrderCount]
    }
}

// MARK: -

extension Template.PruningPreview {

    // MARK: Public Instance Properties

    /// The number of different transitions that would be kept, at every order.
    public var keptCount: Int {
        orderCounts.reduce(0) { $0 + $1.keptCount }
    }

    /// The number of different transitions that would be removed, at every order.
    public var prunedCount: Int {
        orderCounts.reduce(0) { $0 + $1.prunedCount }
    }
}

// MARK: - Equatable

extension Template.PruningPreview: Equatable {
}

// MARK: - Sendable

extension Template.PruningPreview: Sendable {
}
