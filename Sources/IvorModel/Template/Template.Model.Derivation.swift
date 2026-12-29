// © 2026 John Gary Pusey (see LICENSE.md)

extension Template.Model {

    // MARK: Public Nested Types

    /// A change that derived a model from another: which it was, and what it removed.
    public struct Derivation {

        // MARK: Public Initializers

        /// Creates a new derivation.
        ///
        /// - Parameter kind:               The change made.
        /// - Parameter transitionCount:    The number of different transitions it removed.
        /// - Parameter sourceCount:        The number of sources the template had by then.
        public init(kind: Kind,
                    transitionCount: Int,
                    sourceCount: Int) {
            self.kind = kind
            self.sourceCount = sourceCount
            self.transitionCount = transitionCount
        }

        // MARK: Public Instance Properties

        /// The change made.
        public let kind: Kind

        /// The number of sources the template had by then. Those after them in its
        /// ``Template/sources`` were added later, so the change didn’t affect them.
        public let sourceCount: Int

        /// The number of different transitions the change removed, however often each was seen.
        public let transitionCount: Int
    }
}

// MARK: - Codable

extension Template.Model.Derivation: Codable {
}

// MARK: - Hashable

extension Template.Model.Derivation: Hashable {
}

// MARK: - Sendable

extension Template.Model.Derivation: Sendable {
}
