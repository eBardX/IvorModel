// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiNumbers

extension Meter {

    // MARK: Internal Type Methods

    //
    // The beat of `pulse` that a point `offset` into a full bar falls in: its index (from 0), its
    // start and its length, all measured from the start of the full bar. `nil` if `offset` isn't
    // inside the bar, as it never is with no beats.
    //
    internal static func beat(at offset: ScoreDuration,
                              in pulse: [ScoreDuration]) -> (index: Int, start: ScoreDuration, length: ScoreDuration)? {
        var start = ScoreDuration.zero

        for (index, length) in pulse.enumerated() {
            if offset < start + length {
                return (index, start, length)
            }

            start += length
        }

        return nil
    }

    //
    // The start of each beat of `pulse`, measured from the start of a full bar.
    //
    internal static func beatOffsets(of pulse: [ScoreDuration]) -> [ScoreDuration] {
        var start = ScoreDuration.zero

        return pulse.map { length in
            defer { start += length }

            return start
        }
    }

    //
    // The number of whole `length`s in `duration`, rounded down. `length` must be non-zero. Made
    // exact before converting, as `intValue` traps on an inexact number, even a whole one.
    //
    internal static func floorQuotient(_ duration: ScoreDuration,
                                       _ length: ScoreDuration) -> Int {
        floor(duration.numberValue / length.numberValue).exact.intValue
    }

    //
    // What's left of `duration` after taking out as many whole `length`s as fit. `length` must be
    // non-zero.
    //
    internal static func remainder(_ duration: ScoreDuration,
                                   _ length: ScoreDuration) -> ScoreDuration {
        let quotient = floor(duration.numberValue / length.numberValue)

        return ScoreDuration(duration.numberValue - quotient * length.numberValue)
    }
}
