// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// `Work.problems()`, and turning fermata holds into time on conversion.
struct WorkProblemsTests {
}

// MARK: -

extension WorkProblemsTests {
    private typealias Ornamentation = ScoreNotes.Ornamentation

    @Test
    func ambiguousHoldSpan() throws {
        let held = try renderingPart([WrittenNote(0, 1, .c4, Ornamentation(fermata: Fermata()))])
        let moving = try renderingPart([WrittenNote(0, frac(1, 2), .e4), WrittenNote(frac(1, 2), frac(1, 2), .f4)])
        let problems = renderingWork([held, moving]).problems()
        let noteID = try #require(held.strands[0].noteTable.first?.noteID)

        #expect(problems == [Work.Problem(severity: .warning,
                                          kind: .ambiguousHoldSpan,
                                          partIndex: 0,
                                          strandIndex: 0,
                                          strandID: held.strands[0].strandID,
                                          noteID: noteID,
                                          time: .score(0))])
    }

    @Test
    func ambiguousHoldSpan_anotherStrandOfThePart() throws {
        let part = try renderingStrandedPart([[WrittenNote(0, 1, .c5, Ornamentation(fermata: Fermata()))],
                                              [WrittenNote(0, frac(1, 2), .e4), WrittenNote(frac(1, 2), frac(1, 2), .f4)]])
        let problems = renderingWork([part]).problems()

        #expect(problems.map(\.kind) == [.ambiguousHoldSpan])
        #expect(problems.first?.strandIndex == 0)
        #expect(problems.first?.strandID == part.strands[0].strandID)
    }

    @Test
    func appliesFermataHolds_convertsTheHoldsAndDropsTheSigns() throws {
        var part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(fermata: Fermata())),
                                      WrittenNote(frac(1, 2), frac(1, 2), .d4)])

        part.markTable.insert(time: 1, mark: .caesura(nil))

        let work = renderingWork([part])
        let kept = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard))
        let applied = try #require(try work.convert(timeBasis: .wall, pitchNotation: .standard, appliesFermataHolds: true))
        let warped = try #require(work.warped(appliesFermataHolds: true))

        guard case let .standardWall(keptParts, _) = kept.content.cases,
              case let .standardWall(appliedParts, _) = applied.content.cases,
              case let .standardWall(warpedParts, _) = warped.content.cases
        else { Issue.record("Expected standard wall content"); return }

        //
        // Kept: the C4 lasts 2 seconds and keeps its fermata, and the caesura stays. Applied: the
        // C4 lasts 4 seconds, and the signs are gone.
        //
        #expect(keptParts.first?.strands[0].noteTable.map(\.duration) == [wallDuration(2_000), wallDuration(2_000)])
        #expect(keptParts.first?.strands[0].noteTable.hasOrnamentation ?? false)
        #expect(keptParts.first?.markTable.count == 1)
        #expect(appliedParts.first?.strands[0].noteTable.map(\.attack) == [wallTime(0), wallTime(4_000)])
        #expect(!(appliedParts.first?.strands[0].noteTable.hasOrnamentation ?? true))
        #expect(appliedParts.first?.markTable.isEmpty ?? false)
        #expect(warpedParts.first?.strands[0].noteTable.map(\.attack) == [wallTime(0), wallTime(4_000)])
    }

    @Test
    func conflictingArpeggio() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 4), .c4, Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 1, direction: .up))),
                                      WrittenNote(0, frac(1, 4), .e4, Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 1, direction: .down))),
                                      WrittenNote(0, frac(1, 4), .g4, Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 2, direction: .down)))])

        #expect(renderingWork([part]).problems() == [Work.Problem(severity: .error, kind: .conflictingArpeggio, partIndex: 0, time: .score(0))])
    }

    @Test
    func conflictingArpeggio_acrossStrandsOnly() throws {
        let rollUp = Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 1, direction: .up))
        let rollDown = Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 1, direction: .down))
        let stranded = try renderingStrandedPart([[WrittenNote(0, frac(1, 4), .c4, rollUp)],
                                                  [WrittenNote(0, frac(1, 4), .e4, rollDown)]])
        let upper = try renderingPart([WrittenNote(0, frac(1, 4), .c4, rollUp)])
        let lower = try renderingPart([WrittenNote(0, frac(1, 4), .e4, rollDown)])

        #expect(renderingWork([stranded]).problems() == [Work.Problem(severity: .error, kind: .conflictingArpeggio, partIndex: 0, time: .score(0))])
        #expect(renderingWork([upper, lower]).problems().isEmpty)
    }

    @Test
    func conflictingHolds() throws {
        let explicit = { (stretch: Int) in
            let hold = FermataExecution<ScoreTime>.Hold.stretch(FermataStretch(numberValue: Number(stretch)).unsafelyUnwrapped)

            return Ornamentation(fermata: Fermata(execution: FermataExecution(hold: hold)))
        }
        let explicitParts = try [renderingPart([WrittenNote(0, frac(1, 2), .c4, explicit(2))]),
                                 renderingPart([WrittenNote(0, frac(1, 2), .e4, explicit(3))])]
        let defaultParts = try [renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(fermata: Fermata()))]),
                                renderingPart([WrittenNote(0, frac(1, 2), .e4, Ornamentation(fermata: Fermata(shape: .long)))])]
        let agreeingParts = try [renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(fermata: Fermata()))]),
                                 renderingPart([WrittenNote(0, frac(1, 2), .e4, explicit(2))])]

        #expect(renderingWork(explicitParts).problems() == [Work.Problem(severity: .error, kind: .conflictingExplicitHolds, time: .score(0))])
        #expect(renderingWork(defaultParts).problems() == [Work.Problem(severity: .warning, kind: .conflictingDefaultHolds, time: .score(0))])
        #expect(renderingWork(agreeingParts).problems().isEmpty)
    }

    @Test
    func noProblems() throws {
        #expect(try renderingWork([renderingPart([WrittenNote(0, 1, .c4, Ornamentation(graceBefore: graceFigure([.d4]), fermata: Fermata()))])])
            .problems()
            .isEmpty)
    }

    @Test
    func unorderedGraceAmounts() throws {
        let inside = ScoreNotes.GraceExecution(fromMain: .duration(positiveDur(1, 32)))
        let outside = ScoreNotes.GraceExecution(fromPrevious: .duration(positiveDur(1, 32)))
        let unordered = try #require(ScoreNotes.GraceFigure(events: [graceEvent([.d4], execution: inside), graceEvent([.e4], execution: outside)]))
        let ordered = try #require(ScoreNotes.GraceFigure(events: [graceEvent([.d4], execution: outside), graceEvent([.e4], execution: inside)]))
        let part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(graceBefore: ordered)),
                                      WrittenNote(frac(1, 2), frac(1, 2), .c4, Ornamentation(graceBefore: unordered)),
                                      WrittenNote(1, frac(1, 2), .c4, Ornamentation(graceAfter: ordered))])
        let problems = renderingWork([part]).problems()

        //
        // Before a note the outside event must come first; after it, last.
        //
        #expect(problems.map(\.kind) == [.unorderedGraceAmounts, .unorderedGraceAmounts])
        #expect(problems.map(\.time) == [.score(scoreTime(frac(1, 2))), .score(1)])
    }

    @Test
    func wallTime_ambiguousHoldSpansInTimeOrder() throws {
        var heldFirst = NoteTable<WallTime, Pitch>()
        var heldSecond = NoteTable<WallTime, Pitch>()
        var moving = NoteTable<WallTime, Pitch>()

        try heldFirst.insert(attack: wallTime(0),
                             duration: wallDuration(2_000),
                             pitch: .c4,
                             ornamentation: .init(fermata: Fermata()))
        try heldSecond.insert(attack: wallTime(500),
                              duration: wallDuration(2_000),
                              pitch: .e4,
                              ornamentation: .init(fermata: Fermata()))
        moving.insert(attack: wallTime(1_000),
                      duration: wallDuration(500),
                      pitch: .g4)

        let work = Work(content: .standardWall([Part(name: "Flute", noteTable: heldSecond),
                                                Part(name: "Oboe", noteTable: heldFirst),
                                                Part(name: "Clarinet", noteTable: moving)],
                                               KeyTable()))
        let problems = work.problems()

        #expect(problems.map(\.kind) == [.ambiguousHoldSpan, .ambiguousHoldSpan])
        #expect(problems.map(\.partIndex) == [1, 0])
        #expect(problems.map(\.time) == [.wall(wallTime(0)), .wall(wallTime(500))])
    }

    @Test
    func wallTime_noProblems() {
        #expect(makeC4WallWork([(0, 500), (500, 500)]).problems().isEmpty)
    }
}
