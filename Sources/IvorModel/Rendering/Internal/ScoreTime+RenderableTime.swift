// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiNumbers

// MARK: - RenderableTime

extension ScoreTime: RenderableTime {

    // MARK: Internal Type Methods

    internal static func duration(fromNumber number: Number) -> ScoreDuration? {
        ScoreDuration(numberValue: number)
    }

    internal static func number(of duration: ScoreDuration) -> Number {
        duration.numberValue
    }

    // MARK: Internal Initializers

    internal init?(number: Number) {
        self.init(numberValue: number)
    }

    // MARK: Internal Instance Properties

    internal var number: Number {
        numberValue
    }
}
