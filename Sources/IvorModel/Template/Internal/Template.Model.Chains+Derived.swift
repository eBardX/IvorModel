// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiMarkov

extension Template.Model.Chains {

    // MARK: Internal Type Aliases

    internal typealias Chain = MarkovChain<Template.State<TimeType, PitchType>>

    // MARK: Internal Instance Properties

    //
    // The number of different transitions, over every chain and order.
    //
    internal var transitionCount: Int {
        roles.reduce(0) { $0 + (chain(for: $1)?.transitionCount ?? 0) }
    }

    // MARK: Internal Instance Methods

    //
    // These chains with each one replaced by what `transform` makes of it, given its role.
    //
    internal func mapped(_ transform: (Template.ChainRole, Chain) -> Chain) -> Self {
        switch self {
        case let .joint(markovChain):
            .joint(transform(.joint, markovChain))

        case let .separate(duration, pitch):
            .separate(duration: transform(.duration, duration),
                      pitch: transform(.pitch, pitch))
        }
    }
}
