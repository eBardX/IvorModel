// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing

struct HarpPedalerPlanTests {
}

// MARK: -

extension HarpPedalerPlanTests {
    @Test
    func totalCost_everyNoteCovered_isTheMovesCost() {
        let plan = HarpPedaler<ScoreTime>.Plan(cost: 7, moves: [], setting: .allNatural, uncoveredCount: 0)

        #expect(plan.totalCost == 7)
    }

    @Test
    func totalCost_uncoveredNotes_weighAsImpossibleCombinations() {
        let plan = HarpPedaler<ScoreTime>.Plan(cost: 7, moves: [], setting: .allNatural, uncoveredCount: 2)

        #expect(plan.totalCost == 2 * HarpPedaler<ScoreTime>.impossibleCost + 7)
    }
}
