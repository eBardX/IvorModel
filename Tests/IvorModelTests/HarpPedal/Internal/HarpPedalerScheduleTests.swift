// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

// The pedaler's schedule alone, at ♩ = 60. Times are in whole notes.
struct HarpPedalerScheduleTests {
}

// MARK: -

extension HarpPedalerScheduleTests {
    @Test
    func schedule_aFootsLastChangeBeforeTheStart_countsAgainstTheFirstMove() throws {
        //
        // The left foot last moved a second before the start: too soon for another pedal, but not
        // for the same one, and nothing to the right foot.
        //
        let lastChanges: [(foot: HarpPedals.Foot, letter: Pitch.Letter)] = [(.left, .d), (.left, .c), (.right, .f)]
        let costs = try lastChanges.map { foot, letter in
            let pedaler = try makeHarpPedaler([WrittenNote(1, frac(1, 4), "C♯4")],
                                              from: 1,
                                              previousChanges: [foot: (3, [letter])])
            let move = HarpPedaler<ScoreTime>.Move(isLowerInclusive: true, letter: .c, lower: 1, position: .sharp, upper: 1)

            return pedaler.schedule([move]).cost
        }

        #expect(costs[0] > costs[1])
        #expect(costs[1] == costs[2])
    }

    @Test
    func schedule_noMoves_costsNothing() throws {
        let schedule = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4)]).schedule([])

        #expect(schedule.moves.isEmpty)
        #expect(schedule.cost == 0)
    }

    @Test
    func schedule_oneMove_fallsAtItsNote() throws {
        //
        // The candidates are 0, 1/4, 1 and 5/4. The C4 has died away by 1.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .c4),
                                           WrittenNote(1, frac(1, 4), "C♯4")])
        let schedule = pedaler.schedule([HarpPedaler<ScoreTime>.Move(isLowerInclusive: false, letter: .c, lower: 0, position: .sharp, upper: 1)])

        #expect(schedule.moves.map(\.index) == [2])
        #expect(schedule.moves.map(\.move.letter) == [.c])
        #expect(schedule.cost == 0)
    }

    @Test
    func schedule_twoMovesForcedTogether_areImpossibleOnlyOnOneFoot() throws {
        //
        // The only candidate after 0 and up to 1/4 is 1/4 itself.
        //
        let pedaler = try makeHarpPedaler([WrittenNote(0, frac(1, 4), .a4),
                                           WrittenNote(frac(1, 4), frac(1, 4), .a4)])
        let moves = [Pitch.Letter.c, .d, .f].map { letter in
            HarpPedaler<ScoreTime>.Move(isLowerInclusive: false, letter: letter, lower: 0, position: .sharp, upper: scoreTime(frac(1, 4)))
        }
        let oneFoot = pedaler.schedule([moves[0], moves[1]])
        let twoFeet = pedaler.schedule([moves[0], moves[2]])

        #expect(oneFoot.moves.map(\.index) == [1, 1])
        #expect(oneFoot.cost >= HarpPedaler<ScoreTime>.impossibleCost)
        #expect(twoFeet.moves.map(\.index) == [1, 1])
        #expect(twoFeet.cost < HarpPedaler<ScoreTime>.impossibleCost)
    }
}
