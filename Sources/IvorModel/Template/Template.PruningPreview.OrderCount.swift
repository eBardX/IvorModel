// © 2026 John Gary Pusey (see LICENSE.md)

extension Template.PruningPreview {

    // MARK: Public Nested Types

    /// How many transitions of one order pruning would keep and remove.
    public struct OrderCount {

        // MARK: Public Instance Properties

        /// The number of different transitions that would be kept.
        public let keptCount: Int

        /// The order: how many preceding events the transitions depend on, counting the start of a
        /// sequence as one.
        public let order: Int

        /// The number of different transitions that would be removed.
        public let prunedCount: Int
    }
}

// MARK: - Equatable

extension Template.PruningPreview.OrderCount: Equatable {
}

// MARK: - Sendable

extension Template.PruningPreview.OrderCount: Sendable {
}
