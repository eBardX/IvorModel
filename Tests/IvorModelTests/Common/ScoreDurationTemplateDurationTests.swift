// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct ScoreDurationTemplateDurationTests {
}

// MARK: -

extension ScoreDurationTemplateDurationTests {
    @Test
    func templateRatio_dividesDurations() {
        #expect(scoreDuration(3).templateRatio(to: scoreDuration(2)) == Number(numerator: 3, denominator: 2))
    }

    @Test
    func templateRatio_equalDurations_isOne() {
        #expect(scoreDuration(2).templateRatio(to: scoreDuration(2)) == 1)
    }

    @Test
    func templateRatio_zeroOther_isNil() {
        #expect(scoreDuration(2).templateRatio(to: .zero) == nil)
    }

    @Test
    func templateRatio_zeroSelf_isZero() {
        #expect(ScoreDuration.zero.templateRatio(to: scoreDuration(2)) == 0)
    }
}
