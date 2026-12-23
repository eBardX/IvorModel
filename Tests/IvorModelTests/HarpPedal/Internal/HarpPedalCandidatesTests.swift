// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct HarpPedalCandidatesTests {
}

// MARK: -

extension HarpPedalCandidatesTests {
    @Test
    func latest_attackBoundsIt() {
        let candidates = [(time: scoreTime(0), seconds: Number(0)),
                          (time: scoreTime(frac(1, 4)), seconds: Number(1)),
                          (time: scoreTime(frac(1, 2)), seconds: Number(2))]

        #expect(HarpPedalCandidates.latest(in: candidates,
                                           atOrBefore: 5,
                                           attack: scoreTime(frac(1, 4))) == scoreTime(frac(1, 4)))
    }

    @Test
    func latest_emptyCandidates_isNil() {
        #expect(HarpPedalCandidates<ScoreTime>.latest(in: [],
                                                      atOrBefore: 5,
                                                      attack: scoreTime(1)) == nil)
    }

    @Test
    func latest_exactMatch_isIncluded() {
        let candidates = [(time: scoreTime(0), seconds: Number(0)),
                          (time: scoreTime(frac(1, 4)), seconds: Number(1))]

        #expect(HarpPedalCandidates.latest(in: candidates,
                                           atOrBefore: 1,
                                           attack: scoreTime(frac(1, 4))) == scoreTime(frac(1, 4)))
    }

    @Test
    func latest_noneAtOrBefore_isNil() {
        let candidates = [(time: scoreTime(frac(1, 4)), seconds: Number(1))]

        #expect(HarpPedalCandidates.latest(in: candidates,
                                           atOrBefore: frac(1, 2),
                                           attack: scoreTime(1)) == nil)
    }

    @Test
    func latest_secondsBoundIt() {
        let candidates = [(time: scoreTime(0), seconds: Number(0)),
                          (time: scoreTime(frac(1, 4)), seconds: Number(1)),
                          (time: scoreTime(frac(1, 2)), seconds: Number(2))]

        #expect(HarpPedalCandidates.latest(in: candidates,
                                           atOrBefore: frac(3, 2),
                                           attack: scoreTime(frac(1, 2))) == scoreTime(frac(1, 4)))
    }
}
