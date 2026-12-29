// © 2026 John Gary Pusey (see LICENSE.md)

extension Template.Model.Derivation {

    // MARK: Public Nested Types

    /// Which change derived a model from another.
    public enum Kind {
        /// The transitions seen fewer than `minimumCount` times were removed, at `lowestOrder`
        /// and above (see ``Template/pruning(minimumCount:lowestOrder:name:)``).
        case pruned(minimumCount: Int,
                    lowestOrder: Int)

        /// The states, in ascending order, were removed from the chain with the given role (see
        /// ``Template/removingStates(_:from:name:)``).
        case statesRemoved([Template.State<TimeType, PitchType>],
                           role: Template.ChainRole)
    }
}

// MARK: - Codable

extension Template.Model.Derivation.Kind: Codable {
}

// MARK: - Hashable

extension Template.Model.Derivation.Kind: Hashable {
}

// MARK: - Sendable

extension Template.Model.Derivation.Kind: Sendable {
}
