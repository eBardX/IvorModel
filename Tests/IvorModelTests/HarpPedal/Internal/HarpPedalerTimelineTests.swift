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
        // On a wire string, the second note still rings at the last candidate.
        //
        let timeline = HarpPedaler<ScoreTime>.Timeline(candidateSeconds: [0, 1, 2, 3, 10],
                                                       noteSeconds: [0, 2],
                                                       rules: HarpPedalRules(gutRingTime: positiveSeconds(1),
                                                                             wireRingTime: positiveSeconds(9)))

        #expect(timeline.gutRingEnds == [1, 3])
        #expect(timeline.wireRingEnds == [4, 5])
    }
}
