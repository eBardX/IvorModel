// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing

struct HarpPedalRulesTests {
}

// MARK: -

extension HarpPedalRulesTests {
    @Test
    func defaultChangeTime() {
        #expect(HarpPedalRules.defaultChangeTime == positiveSeconds(3))
    }

    @Test
    func defaultSamePedalTime() {
        #expect(HarpPedalRules.defaultSamePedalTime == positiveSeconds(1))
    }

    @Test
    func defaultWireRingTime() {
        #expect(HarpPedalRules.defaultWireRingTime == positiveSeconds(11))
    }

    @Test
    func defaultWireStringTop() {
        #expect(HarpPedalRules.defaultWireStringTop == .f2)
    }

    @Test
    func equality() {
        let rules = HarpPedalRules()

        #expect(rules == HarpPedalRules(changeTime: positiveSeconds(3)))
    }

    @Test
    func inequality() {
        #expect(HarpPedalRules() != HarpPedalRules(changeTime: positiveSeconds(2)))
    }

    @Test
    func init_customValues() {
        let rules = HarpPedalRules(changeTime: positiveSeconds(4),
                                   samePedalTime: positiveSeconds(1, 2),
                                   wireRingTime: positiveSeconds(8),
                                   wireStringTop: .c3)

        #expect(rules.changeTime == positiveSeconds(4))
        #expect(rules.samePedalTime == positiveSeconds(1, 2))
        #expect(rules.wireRingTime == positiveSeconds(8))
        #expect(rules.wireStringTop == .c3)
    }

    @Test
    func init_defaults() {
        let rules = HarpPedalRules()

        #expect(rules.changeTime == HarpPedalRules.defaultChangeTime)
        #expect(rules.samePedalTime == HarpPedalRules.defaultSamePedalTime)
        #expect(rules.wireRingTime == HarpPedalRules.defaultWireRingTime)
        #expect(rules.wireStringTop == HarpPedalRules.defaultWireStringTop)
    }

    @Test
    func properties_areSettable() {
        var rules = HarpPedalRules()

        rules.changeTime = positiveSeconds(5)
        rules.wireStringTop = .e2

        #expect(rules.changeTime == positiveSeconds(5))
        #expect(rules.wireStringTop == .e2)
    }
}
