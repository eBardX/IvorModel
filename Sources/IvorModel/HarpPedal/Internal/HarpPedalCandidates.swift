// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiNumbers

//
// What `Work.harpPedalProbe(_:extraTimes:seconds:)` finds.
//
internal struct HarpPedalCandidates<TimeType: RenderableTime> {

    // MARK: Internal Instance Properties

    //
    // Each written time a change may fall at, with its rendered time in seconds, in time order.
    //
    internal let candidates: [(time: TimeType, seconds: Number)]

    //
    // A rendered time in seconds.
    //
    internal let clock: (TimeType) -> Number

    //
    // The probe's traced rendering.
    //
    internal let traced: Work.TracedRendering
}

// MARK: -

extension HarpPedalCandidates {

    // MARK: Internal Type Methods

    //
    // The latest of `candidates` at or before `seconds` (the earliest a written note sounds) and
    // at or before `attack` (its written attack), if any.
    //
    internal static func latest(in candidates: [(time: TimeType, seconds: Number)],
                                atOrBefore seconds: Number,
                                attack: TimeType) -> TimeType? {
        candidates.last { $0.seconds <= seconds && $0.time <= attack }?.time
    }
}
