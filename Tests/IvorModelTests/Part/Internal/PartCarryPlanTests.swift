// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct PartCarryPlanTests {
}

// MARK: -

extension PartCarryPlanTests {
    @Test
    func init_storesEveryCarry() {
        let entryID = EntryID()
        let plan = Part<ScoreTime, Pitch>.CarryPlan(dynamics: .all,
                                                    harpMuffles: .entries([entryID]),
                                                    harpPedals: .all,
                                                    instruments: .none,
                                                    marks: .entries([entryID]),
                                                    noteTimeRange: scoreTime(1)...scoreTime(2),
                                                    pan: .none,
                                                    pedals: [.sustain: .all],
                                                    strandDynamics: [.none, .all],
                                                    strandInstruments: [.none, .none],
                                                    strandSelections: [.whole, nil])

        #expect(plan.dynamics == .all)
        #expect(plan.instruments == Work.TableCarry.none)
        #expect(plan.harpMuffles == .entries([entryID]))
        #expect(plan.harpPedals == .all)
        #expect(plan.marks == .entries([entryID]))
        #expect(plan.noteTimeRange == scoreTime(1)...scoreTime(2))
        #expect(plan.pan == Work.TableCarry.none)
        #expect(plan.pedals == [.sustain: .all])
        #expect(plan.strandDynamics == [.none, .all])
        #expect(plan.strandInstruments == [.none, .none])
        #expect(plan.strandSelections == [.whole, nil])
    }
}
