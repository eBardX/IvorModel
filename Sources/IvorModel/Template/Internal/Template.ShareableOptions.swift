// © 2026 John Gary Pusey (see LICENSE.md)

extension Template {

    // MARK: Internal Nested Types

    //
    // What generating several parts with one recipe must know of it, whatever its time and pitch
    // types.
    //
    internal protocol ShareableOptions {

        // MARK: Internal Instance Properties

        //
        // Whether the recipe makes sense for several parts at once: nothing in it is about one
        // part's pitches or how many notes it has.
        //
        var isShareable: Bool { get }

        //
        // Whether the recipe has options for a pitch chain of its own.
        //
        var needsPitchChain: Bool { get }

        //
        // The highest order that any chain is used at.
        //
        var topOrder: Int { get }
    }
}

// MARK: -

extension Template.AnyGenerationOptions {

    // MARK: Internal Instance Properties

    internal var shareableOptions: any Template.ShareableOptions {
        switch self {
        case let .absoluteScore(options):
            options

        case let .absoluteWall(options):
            options

        case let .keyboardScore(options):
            options

        case let .keyboardWall(options):
            options

        case let .standardScore(options):
            options

        case let .standardWall(options):
            options
        }
    }
}

// MARK: - Template.ShareableOptions

extension Template.GenerationOptions: Template.ShareableOptions {

    // MARK: Internal Instance Properties

    internal var isShareable: Bool {
        if case .noteCount = length {
            return false
        }

        return cadence == nil
            && constraints.allowedPitches == nil
            && constraints.pitchRange == nil
            && phrase == nil
            && startPitch == nil
            && templateMix == nil
    }

    internal var needsPitchChain: Bool {
        pitchChain != nil
    }

    internal var topOrder: Int {
        max(mainChain.topOrder, pitchChain?.topOrder ?? 0)
    }
}
