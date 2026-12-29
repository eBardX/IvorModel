// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct HarpPedalerTimelineTests {
}

// MARK: -

extension HarpPedalerTimelineTests {
    @Test
    func init_changeTimes_startWhereAChangeIsTooSoon() {
        //
        // A change exactly the limit before is not too soon.
        //
        let timeline = HarpPedaler<ScoreTime>.Timeline(candidateSeconds: [0, 1, 2, 3, 10],
                                                       noteSeconds: [],
                                                       rules: HarpPedalRules(changeTime: positiveSeconds(2),
                                                                             samePedalTime: positiveSeconds(1)))

        #expect(timeline.samePedalStarts == [0, 1, 2, 3, 4])
        #expect(timeline.tooSoonStarts == [0, 0, 1, 2, 4])
    }

    @Test
    func init_nextNotes_areAtOrAfterEachCandidate() {
        let timeline = HarpPedaler<ScoreTime>.Timeline(candidateSeconds: [0, 1, 2, 3],
                                                       noteSeconds: [0, 2],
                                                       rules: HarpPedalRules())

        #expect(timeline.nextNotes == [0, 1, 1, 2])
    }

    @Test
    func init_ringTimes_endWhereANoteHasRungLongEnough() {
        //
        // On a wire string, the second note still rings at the last candidate. The mid register
        // is given the longest time of the others, so theirs is the last of the three to end.
        //
        let timeline = HarpPedaler<ScoreTime>.Timeline(candidateSeconds: [0, 1, 2, 3, 10],
                                                       noteSeconds: [0, 2],
                                                       rules: HarpPedalRules(midLowRingTime: positiveSeconds(2),
                                                                             midRingTime: positiveSeconds(3),
                                                                             highRingTime: positiveSeconds(1),
                                                                             wireRingTime: positiveSeconds(9)))

        #expect(timeline.midLowRingEnds == [2, 4])
        #expect(timeline.midRingEnds == [3, 4])
        #expect(timeline.highRingEnds == [1, 3])
        #expect([0, 1].map(timeline.lastGutRingEnd(at:)) == [3, 4])
        #expect(HarpPedalRules.Register.allCases.map { timeline.ringEnd(at: 0, in: $0) } == [4, 2, 3, 1])
        #expect(timeline.wireRingEnds == [4, 5])
    }
}
