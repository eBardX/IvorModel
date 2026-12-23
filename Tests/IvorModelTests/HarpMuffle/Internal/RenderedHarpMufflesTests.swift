// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct RenderedHarpMufflesTests {
}

// MARK: -

extension RenderedHarpMufflesTests {
    @Test
    func damps_afterTheStartThroughTheEnd() {
        var table = HarpMuffleTable<ScoreTime>()

        table.insert(time: 2, muffle: .bassWire)

        let muffles = RenderedHarpMuffles(table) { $0.numberValue }
        let string = HarpString(.f2)

        #expect(muffles.damps(string, after: 1, through: 3, wireStringTop: .f2))
        #expect(muffles.damps(string, after: 1, through: 2, wireStringTop: .f2))
        #expect(!muffles.damps(string, after: 2, through: 3, wireStringTop: .f2))
        #expect(!muffles.damps(string, after: 0, through: 1, wireStringTop: .f2))
        #expect(!muffles.damps(HarpString(.g2), after: 1, through: 3, wireStringTop: .f2))
    }
}
