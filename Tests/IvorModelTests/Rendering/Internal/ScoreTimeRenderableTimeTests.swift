// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct ScoreTimeRenderableTimeTests {
}

// MARK: -

extension ScoreTimeRenderableTimeTests {
    @Test
    func durationFromNumber() {
        #expect(ScoreTime.duration(fromNumber: frac(3, 4)) == ScoreDuration(numberValue: frac(3, 4)))
    }

    @Test
    func durationFromNumber_negativeIsNil() {
        #expect(ScoreTime.duration(fromNumber: -1) == nil)
    }

    @Test
    func initNumber() {
        #expect(ScoreTime(number: frac(5, 2)) == ScoreTime(numberValue: frac(5, 2)))
    }

    @Test
    func initNumber_negativeIsNil() {
        #expect(ScoreTime(number: -1) == nil)
    }

    @Test
    func number() throws {
        #expect(try #require(ScoreTime(numberValue: frac(7, 4))).number == frac(7, 4))
    }

    @Test
    func numberOf() throws {
        #expect(try ScoreTime.number(of: #require(ScoreDuration(numberValue: frac(1, 8)))) == frac(1, 8))
    }
}
