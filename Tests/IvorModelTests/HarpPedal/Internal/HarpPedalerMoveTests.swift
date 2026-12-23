// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct HarpPedalerMoveTests {
}

// MARK: -

extension HarpPedalerMoveTests {
    @Test
    func init_exclusiveLower() {
        let move = HarpPedaler<WallTime>.Move(isLowerInclusive: false,
                                              letter: .b,
                                              lower: wallTime(0),
                                              position: .flat,
                                              upper: wallTime(500))

        #expect(!move.isLowerInclusive)
        #expect(move.lower == wallTime(0))
        #expect(move.upper == wallTime(500))
    }

    @Test
    func init_storesItsValues() {
        let move = HarpPedaler<ScoreTime>.Move(isLowerInclusive: true,
                                               letter: .f,
                                               lower: scoreTime(1),
                                               position: .sharp,
                                               upper: scoreTime(2))

        #expect(move.isLowerInclusive)
        #expect(move.letter == .f)
        #expect(move.lower == scoreTime(1))
        #expect(move.position == .sharp)
        #expect(move.upper == scoreTime(2))
    }
}
