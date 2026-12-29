// © 2026 John Gary Pusey (see LICENSE.md)

private import XestiMarkov

extension Template.Model {

    // MARK: Public Instance Methods

    /// Returns what removing the given states from a chain would do, without removing them (see
    /// ``Template/removingStates(_:from:name:)``).
    ///
    /// - Parameter states: The states to remove. Any that the chain doesn’t have are ignored.
    /// - Parameter role:   The role of the chain to remove them from.
    ///
    /// - Returns:  The preview, or `nil` if there is no chain with `role`.
    public func removalPreview(of states: Set<Template.State<TimeType, PitchType>>,
                               from role: Template.ChainRole) -> RemovalPreview? {
        guard let markovChain = chains.chain(for: role)
        else { return nil }

        var canStart = false
        var targets: [State: Set<Target>] = [:]
        var transitionCount = 0

        markovChain.forEach { transition in
            if transition.involves(states) {
                transitionCount += 1
            } else if transition.source == .begin, transition.target != .end {
                canStart = true
            }

            if case let .states(sources) = transition.source,
               sources.count == 1 {
                targets[sources[0], default: []].insert(transition.target)
            }
        }

        return RemovalPreview(canStart: canStart,
                              strandedStates: Self._strandedStates(removing: states,
                                                                   targets: targets),
                              transitionCount: transitionCount)
    }

    // MARK: Private Type Aliases

    private typealias State = Template.State<TimeType, PitchType>
    private typealias Target = MarkovChain<State>.Transition.Target

    // MARK: Private Type Methods

    //
    // The states whose every order-1 target is removed, or stranded in turn. `targets` is where
    // each state can go now; one that can already go nowhere isn't in it, so it isn't counted.
    //
    private static func _strandedStates(removing states: Set<State>,
                                        targets: [State: Set<Target>]) -> [State] {
        var gone = Set(states.map { Target.state($0) })
        var remaining = targets.filter { !states.contains($0.key) }
        var stranded: [State] = []

        while true {
            let next = remaining.filter { $0.value.isSubset(of: gone) }.keys

            guard !next.isEmpty
            else { return stranded.sorted() }

            for state in next {
                gone.insert(.state(state))
                remaining[state] = nil
                stranded.append(state)
            }
        }
    }
}
