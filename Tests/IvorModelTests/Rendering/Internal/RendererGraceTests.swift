// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct RendererGraceTests {
}

// MARK: -

extension RendererGraceTests {
    private typealias Moment = Renderer<ScoreTime, Pitch>.Moment

    @Test
    func applyChordDelays_delaysEveryNoteOfTheChord() throws {
        let ornamentation = try ScoreNotes.Ornamentation(graceBefore: graceFigure([.d5], isSlashed: true))
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4, ornamentation),
                                                        WrittenNote(0, frac(1, 2), .e4)])])

        renderer.planGraceFiguresBefore()
        renderer.applyChordDelays()

        #expect(renderer.starts == [frac(1, 64), frac(1, 64)])
    }

    @Test
    func applyChordDelays_withNoDelaysChangesNothing() throws {
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4)])])

        renderer.applyChordDelays()

        #expect(renderer.starts == [0])
    }

    @Test
    func gracePlan_amountsBeatThePlacement() throws {
        let execution = ScoreNotes.GraceExecution(fromMain: .duration(positiveDur(1, 16)), placement: .beforeBeat)
        let figure = try graceFigure([.e4], execution: execution)
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                                        WrittenNote(frac(1, 4), frac(1, 2), .d4, ScoreNotes.Ornamentation(graceBefore: figure))])])
        let plan = try #require(renderer.gracePlan(of: 1, isBefore: true))

        #expect(plan.outside == 0)
        #expect(plan.inside == frac(1, 16))
    }

    //
    // Before the beat, a lone unslashed grace note takes half the note before it, and a slashed one
    // a sixty-fourth; on the beat, they take the same from the main note.
    //
    @Test(arguments: [(false, GracePlacement.beforeBeat, frac(1, 8), Number(0)),
                      (false, .onBeat, 0, frac(1, 4)),
                      (true, .beforeBeat, frac(1, 64), 0),
                      (true, .onBeat, 0, frac(1, 64))])
    func gracePlan_followsThePlacement(isSlashed: Bool,
                                       placement: GracePlacement,
                                       outside: Number,
                                       inside: Number) throws {
        let figure = try graceFigure([.e4], isSlashed: isSlashed, execution: ScoreNotes.GraceExecution(placement: placement))
        let mainNote = WrittenNote(frac(1, 4), frac(1, 2), .d4, ScoreNotes.Ornamentation(graceBefore: figure))
        let opposite: GracePlacement = placement == .onBeat ? .beforeBeat : .onBeat
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4), mainNote])],
                                        rules: InterpretationRules(grace: GraceRules(slashedPlacement: opposite, unslashedPlacement: opposite)))
        let plan = try #require(renderer.gracePlan(of: 1, isBefore: true))

        #expect(plan.outside == outside)
        #expect(plan.inside == inside)
    }

    @Test
    func gracePlan_ignoresAPlacementAfterANoteOrOnAnEvent() throws {
        let placement = ScoreNotes.GraceExecution(placement: .beforeBeat)
        let event = try #require(ScoreNotes.GraceFigure.Event(pitches: [.e4], length: nil, execution: placement))
        let before = try #require(ScoreNotes.GraceFigure(events: [event], isSlashed: true))
        let after = try graceFigure([.e4], isSlashed: true, execution: placement)
        let both = ScoreNotes.Ornamentation(graceBefore: before, graceAfter: after)
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, both),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .d4)])])

        for isBefore in [true, false] {
            let plan = try #require(renderer.gracePlan(of: 0, isBefore: isBefore))

            #expect(plan.outside == 0)
            #expect(plan.inside == frac(1, 64))
        }
    }

    @Test
    func planGraceFiguresAfter_takesTheEndOfTheMainNote() throws {
        let ornamentation = try ScoreNotes.Ornamentation(graceAfter: graceFigure([.d4, .e4]))
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4, ornamentation)])])

        renderer.planGraceFiguresAfter()

        let events = renderer.afterEvents[0]

        #expect(renderer.ends == [frac(15, 32)])
        #expect(events.map(\.start) == [frac(15, 32), frac(31, 64)])
        #expect(events.map(\.end) == [frac(31, 64), frac(1, 2)])
        #expect(events.map(\.pitches) == [[.d4], [.e4]])
    }

    @Test
    func planGraceFiguresBefore_appoggiaturaTakesHalfTheMainNote() throws {
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4, ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4])))])])

        renderer.planGraceFiguresBefore()

        let events = renderer.beforeEvents[0]

        #expect(events.map(\.start) == [0])
        #expect(events.map(\.end) == [frac(1, 4)])
        #expect(renderer.chordDelays[Moment(part: 0, time: 0)] == frac(1, 4))
        #expect(renderer.starts == [0])
    }

    @Test
    func planGraceFiguresBefore_fromPreviousShortensTheNoteBefore() throws {
        let figure = try graceFigure([.e4], execution: ScoreNotes.GraceExecution(fromPrevious: .duration(positiveDur(1, 16))))
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4),
                                                        WrittenNote(frac(1, 2), frac(1, 2), .d4, ScoreNotes.Ornamentation(graceBefore: figure))])])

        renderer.planGraceFiguresBefore()

        #expect(renderer.ends[0] == frac(7, 16))
        #expect(renderer.beforeEvents[1].map(\.start) == [frac(7, 16)])
        #expect(renderer.beforeEvents[1].map(\.end) == [frac(1, 2)])
        #expect((renderer.chordDelays[Moment(part: 0, time: frac(1, 2))] ?? 0) == 0)
    }

    @Test
    func planGraceFiguresBefore_withoutFiguresChangesNothing() throws {
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4)])])

        renderer.planGraceFiguresBefore()
        renderer.planGraceFiguresAfter()

        #expect(renderer.beforeEvents[0].isEmpty)
        #expect(renderer.afterEvents[0].isEmpty)
        #expect(renderer.ends == [frac(1, 2)])
        #expect(renderer.starts == [0])
    }

    @Test(arguments: [(true, ScoreNotes.Amount.duration(positiveDur(1, 32))),
                      (false, .share(proportion(1, 8)))])
    func resolvedGraceFigure_givesEachEventItsAmount(asDurations: Bool,
                                                     amount: ScoreNotes.Amount) throws {
        let figure = try graceFigure([.e4, .f4], isSlashed: true, execution: ScoreNotes.GraceExecution(fromPrevious: .duration(positiveDur(1, 16))))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                                        WrittenNote(frac(1, 4), frac(1, 2), .d4, ScoreNotes.Ornamentation(graceBefore: figure))])])
        let resolved = try #require(renderer.resolvedGraceFigure(of: 1, isBefore: true, asDurations: asDurations))

        #expect(resolved.execution == nil)
        #expect(resolved.isSlashed)
        #expect(resolved.events.map(\.pitches) == [[.e4], [.f4]])
        #expect(resolved.events.map(\.execution) == Array(repeating: ScoreNotes.GraceExecution(fromPrevious: amount), count: 2))
    }

    @Test
    func resolvedGraceFigure_withNoFigureIsNil() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4])))])])

        #expect(renderer.resolvedGraceFigure(of: 0, isBefore: true, asDurations: true) != nil)
        #expect(renderer.resolvedGraceFigure(of: 0, isBefore: false, asDurations: true) == nil)
    }
}
