// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiMarkov

extension MarkovChain.Transition {

    // MARK: Internal Instance Methods

    //
    // Whether this leads from, through or to any of `states`.
    //
    internal func involves(_ states: Set<State>) -> Bool {
        if case let .state(state) = target,
           states.contains(state) {
            return true
        }

        return switch source {
        case .begin,
             .zero:
            false

        case let .beginStates(sources),
             let .states(sources):
            sources.contains { states.contains($0) }
        }
    }
}
