// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

private import XestiMarkov

extension Template {

    // MARK: Public Instance Methods

    /// Returns a new template without the given states — a wrong note, say, or a stray cluster —
    /// so that generation never uses them.
    ///
    /// Every transition from, through or to one of the states is removed from the chain with the
    /// given role, at every order. Nothing is joined up: removing B from A B C leaves nothing
    /// leading from A to C. A state left with no way on stops generation, unless it backs off (see
    /// ``GenerationOptions/backsOff``); use ``Model/removalPreview(of:from:)`` to find those.
    ///
    /// Where the template records pitches or durations as they are, the values that no remaining
    /// state uses go from its vocabulary, so that a removed outlier no longer widens the pitch
    /// range. Where it records them relatively, or not at all, the vocabulary stays as it is.
    ///
    /// This template is unchanged, and may be locked. The new one records the removal in its
    /// model’s ``Model/derivations``; its recipe, sources and setting are this template’s.
    ///
    /// - Parameter states: The states to remove. Any that the chain doesn’t have are ignored.
    /// - Parameter role:   The role of the chain to remove them from.
    /// - Parameter name:   The display name of the new template. Its whitespace is normalized to
    ///                     a single line.
    ///
    /// - Returns:  A new ``Template``, with a new ID.
    ///
    /// - Throws:   ``Template/Error/incompatibleOptions`` if the template has no chain with
    ///             `role`, or its states are of other time or pitch types.
    public func removingStates<T>(_ states: Set<State<T, some Any>>,
                                  from role: ChainRole,
                                  name: String) throws(Error) -> Self where T.DurationType: TemplateDuration {
        try derived(name: name,
                    by: StateRemover(role: role,
                                     sourceCount: sources.count,
                                     states: states))
    }

    // MARK: Private Nested Types

    private struct StateRemover<TimeType: TimeProtocol, PitchType: TemplatePitch>: ModelTransformer where TimeType.DurationType: TemplateDuration {
        fileprivate let role: ChainRole
        fileprivate let sourceCount: Int
        fileprivate let states: Set<State<TimeType, PitchType>>

        //
        // Called only through its protocol, which swiftformat can’t see.
        //
        // swiftformat:disable:next unusedPrivateDeclarations
        fileprivate func transform<T, P>(_ model: Model<T, P>) throws(Template.Error) -> Model<T, P> where T.DurationType: TemplateDuration {
            guard State<T, P>.self == State<TimeType, PitchType>.self,
                  let states = states as? Set<State<T, P>>,
                  let markovChain = model.chains.chain(for: role)
            else { throw .incompatibleOptions }

            let removed = states.intersection(markovChain.states)
            let chains = model.chains.mapped { $0 == role ? $1.filtered { !$0.involves(removed) } : $1 }
            let derivation = Model<T, P>.Derivation(kind: .statesRemoved(removed.sorted(),
                                                                         role: role),
                                                    transitionCount: model.chains.transitionCount - chains.transitionCount,
                                                    sourceCount: sourceCount)

            return Model(chains: chains,
                         vocabulary: model.vocabulary.removingValues(of: removed,
                                                                     notIn: chains.chain(for: role)?.states ?? []),
                         derivations: model.derivations + [derivation])
        }
    }
}
