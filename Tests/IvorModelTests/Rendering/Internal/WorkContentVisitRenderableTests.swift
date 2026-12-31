// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkContentVisitRenderableTests {
}

// MARK: -

extension WorkContentVisitRenderableTests {
    @Test(arguments: [(TimeBasis.score, PitchNotation.absolute, "ScoreTime Frequency"),
                      (.score, .keyboard, "ScoreTime NoteNumber"),
                      (.score, .standard, "ScoreTime Pitch"),
                      (.wall, .absolute, "WallTime Frequency"),
                      (.wall, .keyboard, "WallTime NoteNumber"),
                      (.wall, .standard, "WallTime Pitch")])
    func visitRenderable_handsOverTheConcreteTypes(timeBasis: TimeBasis,
                                                   pitchNotation: PitchNotation,
                                                   typeNames: String) throws {
        let visit = try Work.Content.empty(timeBasis: timeBasis, pitchNotation: pitchNotation).visitRenderable(RenderableContentRecorder())

        #expect(visit.typeNames == typeNames)
        #expect(visit.partIDs.isEmpty)
        #expect((visit.clock.eighth != nil) == (timeBasis == .score))
    }

    @Test
    func visitRenderable_handsOverThePartsAndTheClock() throws {
        let parts = try [renderingPart([WrittenNote(0, frac(1, 4), .c4)]), renderingPart([])]
        let keyTable = try makeKeyTable([(0, 2)])
        let visit = try renderingWork(parts, keyTable: keyTable).content.visitRenderable(RenderableContentRecorder())

        #expect(visit.partIDs == parts.map(\.partID))
        #expect(visit.clock.key(0) == keyTable.key(at: 0))
        #expect(visit.clock.key(0) != nil)
    }

    @Test
    func visitRenderable_throwsWhatTheVisitorThrows() throws {
        let content = Work.Content.empty(timeBasis: .wall, pitchNotation: .keyboard)

        #expect(throws: Work.Error.workIsLocked) {
            try content.visitRenderable(RenderableContentRecorder(error: .workIsLocked))
        }
    }
}
