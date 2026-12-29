// © 2026 John Gary Pusey (see LICENSE.md)

extension Template.Model {

    // MARK: Public Nested Types

    /// What removing some states from a chain would do (see ``removalPreview(of:from:)``).
    public struct RemovalPreview {

        // MARK: Public Instance Properties

        /// A Boolean value indicating whether any state could still start a sequence.
        public let canStart: Bool

        /// The states that would be left with no way on, in ascending order: neither to another
        /// state nor to the end of a sequence. It includes those that removing these in turn
        /// would strand.
        public let strandedStates: [Template.State<TimeType, PitchType>]

        /// The number of different transitions that would be removed, however often each was
        /// seen. It doesn’t count those of ``strandedStates``.
        public let transitionCount: Int
    }
}

// MARK: - Equatable

extension Template.Model.RemovalPreview: Equatable {
}

// MARK: - Sendable

extension Template.Model.RemovalPreview: Sendable {
}
