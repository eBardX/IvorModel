// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct RendererArpeggioTests {
}

// MARK: -

extension RendererArpeggioTests {
    //
    // At ♩ = 60, sixty milliseconds is three two-hundredths of a whole note.
    //
    @Test(arguments: [(frac(1, 4), frac(3, 200)), (frac(1, 64), frac(1, 128))])
    func defaultRollSpread_isCapped(shortest: Number,
                                    spread: Number) {
        #expect(isClose(makeRenderer([]).defaultRollSpread(shortest: shortest, toneCount: 2, at: 0), spread))
    }

    @Test
    func rollArpeggios_aTotalSpreadIsSharedAmongTheGaps() throws {
        let roll = ScoreNotes.Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 1,
                                                                          execution: ScoreNotes.ArpeggioExecution(spread: .total(proportion(1, 2)))))
        var renderer = try makeRenderer([renderingPart([.c4, .e4, .g4].map { WrittenNote(0, frac(1, 4), $0, roll) })])

        renderer.rollArpeggios()

        //
        // Half of the quarter-note chord, over two gaps.
        //
        #expect(renderer.starts.sorted() == [0, frac(1, 16), frac(1, 8)])
    }

    @Test
    func rollArpeggios_doesNotRollAcrossParts() throws {
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, rollOrnamentation())]),
                                         renderingPart([WrittenNote(0, frac(1, 4), .e4, rollOrnamentation())])])

        renderer.rollArpeggios()

        #expect(renderer.starts == [0, 0])
    }

    @Test
    func rollArpeggios_downFirstOnBeat() throws {
        var renderer = try makeRenderer([renderingPart([.c4, .e4, .g4].map { WrittenNote(0, frac(1, 4), $0, rollOrnamentation(direction: .down)) })])

        renderer.rollArpeggios()

        let starts = Dictionary(uniqueKeysWithValues: zip(renderer.sources.map(\.startPitch), renderer.starts))

        #expect(starts == [.c4: frac(1, 16), .e4: frac(1, 32), .g4: 0])
        #expect(renderer.ends == [frac(1, 4), frac(1, 4), frac(1, 4)])
    }

    @Test
    func rollArpeggios_lastOnBeatEndsTheNoteBeforeWhereTheRollBegins() throws {
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c3)] +
                [.c4, .e4, .g4].map { WrittenNote(frac(1, 2), frac(1, 4), $0, rollOrnamentation(anchor: .lastOnBeat)) })])

        renderer.rollArpeggios()

        let starts = Dictionary(uniqueKeysWithValues: zip(renderer.sources.map(\.startPitch), renderer.starts))
        let ends = Dictionary(uniqueKeysWithValues: zip(renderer.sources.map(\.startPitch), renderer.ends))

        #expect(ends[.c3] == frac(7, 16))
        #expect(starts == [.c3: 0, .c4: frac(7, 16), .e4: frac(15, 32), .g4: frac(1, 2)])
    }

    @Test
    func rollArpeggios_rollsAcrossStrands() throws {
        var renderer = try makeRenderer([renderingStrandedPart([[WrittenNote(0, frac(1, 4), .c4, rollOrnamentation())],
                                                                [WrittenNote(0, frac(1, 4), .e4, rollOrnamentation())]])])

        renderer.rollArpeggios()

        #expect(renderer.starts == [0, frac(1, 32)])
    }

    @Test
    func rollArpeggios_theRulesSpreadIsInSeconds() throws {
        let roll = ScoreNotes.Ornamentation(arpeggio: ScoreNotes.Arpeggio(group: 1))
        let rules = InterpretationRules(arpeggio: ArpeggioRules(spread: .perTone(positiveSeconds(1, 8))))
        var renderer = try makeRenderer([renderingPart([.c4, .e4].map { WrittenNote(0, frac(1, 4), $0, roll) }, rules: rules)])

        renderer.rollArpeggios()

        //
        // At ♩ = 60, an eighth of a second is a thirty-second note.
        //
        #expect(renderer.starts.min() == 0)
        #expect(isClose(renderer.starts.max() ?? 0, frac(1, 32)))
    }

    @Test
    func rollArpeggios_withoutArpeggiosChangesNothing() throws {
        var renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                                        WrittenNote(0, frac(1, 4), .e4)])])

        renderer.rollArpeggios()

        #expect(renderer.starts == [0, 0])
    }

    //
    // A chord's notes are in order from the highest.
    //
    @Test
    func rolls_groupsTonesAndLeavesOutALoneOne() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .b4),
                                                        WrittenNote(0, frac(1, 4), .g4, rollOrnamentation(group: 2)),
                                                        WrittenNote(0, frac(1, 4), .e4, rollOrnamentation()),
                                                        WrittenNote(0, frac(1, 4), .c4, rollOrnamentation())])])

        #expect(renderer.rolls() == [Renderer<ScoreTime, Pitch>.RollKey(group: 1, part: 0, time: 0): [2, 3]])
    }

    @Test
    func rollSpread_aTotalIsSharedAmongTheGaps() {
        #expect(makeRenderer([]).rollSpread(.total(proportion(1, 2)), shortest: frac(1, 4), toneCount: 3, at: 0) == frac(1, 16))
    }

    @Test
    func rollSpread_ofTonesFollowsTheirExecution() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, rollOrnamentation()),
                                                        WrittenNote(0, frac(1, 4), .e4, rollOrnamentation()),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .c4),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .e4)])])

        #expect(renderer.rollSpread(of: [0, 1]) == frac(1, 32))
        #expect(renderer.rollSpread(of: [0]) == nil)
        #expect(renderer.rollSpread(of: [2, 3]) == nil)
    }
}
