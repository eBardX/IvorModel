// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct WorkStrandGenerationStartTests {
}

// MARK: -

extension WorkStrandGenerationStartTests {
    @Test
    func codable() throws {
        let starts: [Work.StrandGeneration.Start] = [.score(3), .wall(wallTime(1_500))]

        #expect(try codingRoundTrip(starts) == starts)
    }

    @Test
    func hashable() {
        let starts: Set<Work.StrandGeneration.Start> = [.score(0), .score(0), .score(1), .wall(.zero)]

        #expect(starts.count == 3)
    }

    @Test
    func init_wrapsEitherKindOfTime() {
        #expect(Work.StrandGeneration.Start(scoreTime(2)) == .score(2))
        #expect(Work.StrandGeneration.Start(wallTime(250)) == .wall(wallTime(250)))
    }

    @Test
    func timeAs_otherTimeBasis_isNil() {
        #expect(Work.StrandGeneration.Start.score(2).time(as: WallTime.self) == nil)
        #expect(Work.StrandGeneration.Start.wall(.zero).time(as: ScoreTime.self) == nil)
    }

    @Test
    func timeAs_ownTimeBasis_isTheTime() {
        #expect(Work.StrandGeneration.Start.score(2).time(as: ScoreTime.self) == 2)
        #expect(Work.StrandGeneration.Start.wall(wallTime(250)).time(as: WallTime.self) == wallTime(250))
    }

    @Test
    func timeBasis() {
        #expect(Work.StrandGeneration.Start.score(0).timeBasis == .score)
        #expect(Work.StrandGeneration.Start.wall(.zero).timeBasis == .wall)
    }
}
