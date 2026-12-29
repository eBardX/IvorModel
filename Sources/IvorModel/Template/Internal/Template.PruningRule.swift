// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiMarkov

extension Template {

    // MARK: Internal Nested Types

    //
    // Which transitions pruning keeps (see `pruning(minimumCount:lowestOrder:name:)`).
    //
    internal struct PruningRule {

        // MARK: Internal Initializers

        internal init(minimumCount: Int,
                      lowestOrder: Int) throws(Error) {
            guard minimumCount >= 2,
                  lowestOrder >= 1
            else { throw .invalidPruning }

            self.lowestOrder = lowestOrder
            self.minimumCount = minimumCount
        }

        // MARK: Internal Instance Properties

        internal let lowestOrder: Int
        internal let minimumCount: Int
    }
}

// MARK: -

extension Template.PruningRule {

    // MARK: Internal Instance Methods

    //
    // At order 1, a transition from the beginning or to the end is always kept, so that a sequence
    // can still start and finish.
    //
    internal func keeps(_ transition: MarkovChain<some Any>.Transition) -> Bool {
        guard transition.source.order >= lowestOrder,
              transition.weight < minimumCount
        else { return true }

        return transition.source.order == 1 && (transition.source == .begin || transition.target == .end)
    }
}

// MARK: - Sendable

extension Template.PruningRule: Sendable {
}
