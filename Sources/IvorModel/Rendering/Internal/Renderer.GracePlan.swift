// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiNumbers

extension Renderer {

    // MARK: Internal Nested Types

    //
    // How a grace figure shares its time: `outside`, taken from the neighbor on its side (before
    // the beat, for a figure before; after the release, for a figure after), `inside`, taken from
    // the main note, and each event's length, in order, summing to the two.
    //
    internal struct GracePlan {

        // MARK: Internal Instance Properties

        internal let inside: Number
        internal let lengths: [Number]
        internal let outside: Number
    }
}

// MARK: -

extension Renderer.GracePlan {

    // MARK: Internal Instance Methods

    //
    // How much of each event's length is outside and how much inside. The events are played in
    // order, so for a figure before its note the first ones use up the time outside, and for a
    // figure after it the time inside.
    //
    internal func amounts(isBefore: Bool) -> [(outside: Number, inside: Number)] {
        var remaining = isBefore ? outside : inside

        return lengths.map { length in
            let first = min(length, remaining)

            remaining -= first

            return isBefore ? (first, length - first) : (length - first, first)
        }
    }
}
