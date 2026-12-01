// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing

struct WorkHarpPedalIssueTimingTests {
}

// MARK: -

extension WorkHarpPedalIssueTimingTests {
    @Test
    func equality() {
        let timing1 = Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                 recommended: wallDuration(3_000))
        let timing2 = Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                 recommended: wallDuration(3_000))

        #expect(timing1 == timing2)
    }

    @Test
    func hashable() {
        let timings: Set = [Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                       recommended: wallDuration(3_000)),
                            Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                       recommended: wallDuration(3_000)),
                            Work.HarpPedalIssue.Timing(elapsed: wallDuration(2_000),
                                                       recommended: wallDuration(3_000))]

        #expect(timings.count == 2)
    }

    @Test
    func inequality_elapsed() {
        let timing1 = Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                 recommended: wallDuration(3_000))
        let timing2 = Work.HarpPedalIssue.Timing(elapsed: wallDuration(2_000),
                                                 recommended: wallDuration(3_000))

        #expect(timing1 != timing2)
    }

    @Test
    func inequality_recommended() {
        let timing1 = Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                 recommended: wallDuration(3_000))
        let timing2 = Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                 recommended: wallDuration(4_000))

        #expect(timing1 != timing2)
    }

    @Test
    func init_storesItsValues() {
        let timing = Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_500),
                                                recommended: wallDuration(3_000))

        #expect(timing.elapsed == wallDuration(1_500))
        #expect(timing.recommended == wallDuration(3_000))
    }
}
