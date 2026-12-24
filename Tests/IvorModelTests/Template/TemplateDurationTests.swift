// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct TemplateDurationTests {
}

// MARK: -

extension TemplateDurationTests {
    @Test
    func templateRatio_equalDurations_isOneForEveryConformer() {
        #expect(scoreDuration(3).templateRatio(to: scoreDuration(3)) == 1)
        #expect(wallDuration(250).templateRatio(to: wallDuration(250)) == 1)
    }

    @Test
    func templateRatio_inverseRatiosDiffer() {
        #expect(scoreDuration(2).templateRatio(to: scoreDuration(1)) != scoreDuration(1).templateRatio(to: scoreDuration(2)))
        #expect(wallDuration(1_000).templateRatio(to: wallDuration(500)) != wallDuration(500).templateRatio(to: wallDuration(1_000)))
    }

    @Test
    func templateRatio_scoreDuration_isExactRatio() {
        #expect(scoreDuration(1).templateRatio(to: scoreDuration(4)) == Number(numerator: 1, denominator: 4))
    }

    @Test
    func templateRatio_zeroOther_isNilForEveryConformer() {
        #expect(scoreDuration(1).templateRatio(to: .zero) == nil)
        #expect(wallDuration(250).templateRatio(to: .zero) == nil)
    }
}
