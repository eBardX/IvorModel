// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

// `Work.harpPedalProbe(_:extraTimes:seconds:)` on a standard score-time work at ♩ = 60, so a quarter
// note (1/4) lasts a second.
struct WorkHarpPedalCandidatesTests {
}

// MARK: -

extension WorkHarpPedalCandidatesTests {
    @Test
    func harpPedalProbe_candidates_areTheAttacksAndReleasesInSeconds() throws {
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 2), frac(1, 4), .d4)])
        let part = try firstScorePart(of: work)
        let probe = try work.harpPedalProbe(part, seconds: wallSeconds)

        #expect(probe.candidates.map(\.time) == [0, frac(1, 4), frac(1, 2), frac(3, 4)].map(scoreTime))
        #expect(probe.candidates.map(\.seconds) == [0, 1, 2, 3])
    }

    @Test
    func harpPedalProbe_clock_isTheRenderedWorksSeconds() throws {
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])
        let probe = try work.harpPedalProbe(firstScorePart(of: work), seconds: wallSeconds)

        #expect(probe.clock(scoreTime(1)) == 4)
    }

    @Test
    func harpPedalProbe_extraTimes_areIncluded() throws {
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])
        let probe = try work.harpPedalProbe(firstScorePart(of: work),
                                            extraTimes: [scoreTime(1)],
                                            seconds: wallSeconds)

        #expect(probe.candidates.map(\.time) == [0, frac(1, 4), 1].map(scoreTime))
        #expect(probe.candidates.last?.seconds == 4)
    }

    @Test
    func harpPedalProbe_noNotes_hasNoCandidates() throws {
        let work = try harpWork([])
        let probe = try work.harpPedalProbe(firstScorePart(of: work), seconds: wallSeconds)

        #expect(probe.candidates.isEmpty)
    }

    @Test
    func harpPedalProbe_sharedTime_appearsOnce() throws {
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 4), frac(1, 4), .d4)])
        let probe = try work.harpPedalProbe(firstScorePart(of: work),
                                            extraTimes: [scoreTime(frac(1, 4))],
                                            seconds: wallSeconds)

        #expect(probe.candidates.map(\.time) == [0, frac(1, 4), frac(1, 2)].map(scoreTime))
    }

    @Test
    func harpPedalProbe_unknownPart_hasNoCandidates() throws {
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])
        let other = try harpPart([WrittenNote(0, frac(1, 4), .c4)], entries: [(0, "")])
        let probe = try work.harpPedalProbe(other, seconds: wallSeconds)

        #expect(probe.candidates.isEmpty)
    }
}
