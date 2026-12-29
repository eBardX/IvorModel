// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

extension Template {

    // MARK: Public Nested Types

    /// A template’s analysis at its concrete time and pitch types: its Markov chains of states,
    /// the vocabulary of concrete values its source contained, and how it was derived from another
    /// template’s, if it was.
    public struct Model<TimeType: TimeProtocol, PitchType: TemplatePitch> where TimeType.DurationType: TemplateDuration {

        // MARK: Public Initializers

        /// Creates a new model.
        ///
        /// - Parameter chains:         The Markov chains of states.
        /// - Parameter vocabulary:     The concrete values the source contained. Defaults to an
        ///                             empty vocabulary.
        /// - Parameter derivations:    The changes that derived the model from an analysis, in
        ///                             order. Defaults to none.
        public init(chains: Chains,
                    vocabulary: Vocabulary<TimeType, PitchType> = Vocabulary(),
                    derivations: [Derivation] = []) {
            self.chains = chains
            self.derivations = derivations
            self.vocabulary = vocabulary
        }

        // MARK: Public Instance Properties

        /// The Markov chains of states.
        public let chains: Chains

        /// The changes that derived the model from an analysis, in the order they were made.
        /// Empty for one straight from an analysis.
        public let derivations: [Derivation]

        /// The concrete values the source contained.
        public let vocabulary: Vocabulary<TimeType, PitchType>
    }
}

// MARK: - Codable

extension Template.Model: Codable {
}

// MARK: - Sendable

extension Template.Model: Sendable {
}
