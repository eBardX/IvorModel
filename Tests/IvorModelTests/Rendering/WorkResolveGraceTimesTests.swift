// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkResolveGraceTimesTests {
}

// MARK: -

extension WorkResolveGraceTimesTests {
    //
    // Three grace notes that share a quarter of the note before them take a twelfth each.
    //
    @Test
    func figuresAmountIsSharedOut() throws {
        let figure = try graceFigure([.d4, .e4, .f4], execution: ScoreNotes.GraceExecution(fromPrevious: .share(proportion(1, 4))))
        let work = try renderingWork([renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                                     WrittenNote(frac(1, 4), frac(1, 4), .g4, ScoreNotes.Ornamentation(graceBefore: figure))])])
        let part = try #require(work.resolvingGraceTimes().part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))
        let resolved = try #require(part.strands[0].noteTable.last?.ornamentation?.graceBefore)

        #expect(resolved.execution == nil)
        #expect(resolved.events.map(\.execution) == Array(repeating: ScoreNotes.GraceExecution(fromPrevious: .share(proportion(1, 12))), count: 3))
    }

    @Test
    func figureWithNoExecutionIsLeftAlone() throws {
        let work = try renderingWork([renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4])))])])

        #expect(try work.resolvingGraceTimes() == work)
    }

    @Test(arguments: 0..<24)
    func soundsTheSame(seed: Int) throws {
        var random = RandomOrnaments(seed: seed)
        let work = try random.work()
        let difference = try OrnamentSound(work.resolvingGraceTimes()).difference(from: OrnamentSound(work))

        #expect(difference.isEmpty)
    }
}
