// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension HarpPedaler {

    // MARK: Internal Type Properties

    //
    // The costs a schedule weighs: two pedals moved at once by one foot, adjacent or not, above
    // everything, so that happens only where the notes leave no other way (and then `separated()`
    // takes it apart); a ringing gut or nylon string below the other warnings, since a muffle after
    // its note clears it; and a placement away from the affected note well below all of them.
    //
    internal static var impossibleCost: Int {
        100_000
    }

    // MARK: Internal Instance Methods

    //
    // When each of `moves` falls, and what that costs. The feet are scheduled apart.
    //
    internal func schedule(_ moves: [Move]) -> (moves: [(index: Int, move: Move)], cost: Int) {
        let left = _footMoves(moves, foot: .left)
        let right = _footMoves(moves, foot: .right)
        let leftSchedule = _schedule(left, foot: .left)
        let rightSchedule = _schedule(right, foot: .right)

        return (zip(leftSchedule.indices + rightSchedule.indices, left + right).map { ($0, $1) },
                leftSchedule.cost + rightSchedule.cost)
    }

    // MARK: Private Type Aliases

    private typealias Schedule = (indices: [Int], cost: Int)

    //
    // The least cost of a foot's moves up to one of them, for each state: a candidate in the move's
    // window, twice over, for the move alone there and for the move sharing it with the one before.
    // `previous` is the state of the move before that gives it.
    //
    private typealias Step = [(cost: Int, previous: Int)]

    // MARK: Private Type Properties

    private static var gutRingCost: Int {
        50
    }

    private static var notAtAffectedNoteCost: Int {
        10
    }

    //
    // The cost of a state no schedule reaches: above any schedule's, but safe to add to.
    //
    private static var unreachableCost: Int {
        .max / 2
    }

    private static var warningCost: Int {
        100
    }

    // MARK: Private Type Methods

    //
    // The state of `step`, among those of the candidates at `positions` in its window, that costs
    // least; the last of equals.
    //
    private static func _cheapest(_ step: Step,
                                  positions: Range<Int>) -> (cost: Int, state: Int) {
        var best = (cost: Int.max, state: 0)

        for state in (2 * positions.lowerBound)..<(2 * positions.upperBound) where step[state].cost <= best.cost {
            best = (step[state].cost, state)
        }

        return best
    }

    // MARK: Private Instance Methods

    //
    // The candidates (by index) in a move's window.
    //
    private func _candidates(_ move: Move) -> [Int] {
        let first = candidates.partitioningIndex { move.isLowerInclusive ? $0.time >= move.lower : $0.time > move.lower }
        let end = candidates.partitioningIndex { $0.time > move.upper }

        return Array(first..<max(first, end))
    }

    //
    // The first of a foot's steps: `move` alone at each candidate of its window, counting the
    // foot's last change before the start.
    //
    private func _firstStep(_ move: Move,
                            window: [Int],
                            foot: HarpPedals.Foot) -> Step {
        let previous = previousChanges[foot]
        let isSamePedal = previous?.letters.count == 1 && previous?.letters.first == move.letter
        let limit = (isSamePedal ? rules.samePedalTime : rules.changeTime).duration.numberValue

        return window.flatMap { index in
            var cost = _placementCost(move, at: index)

            if let previous,
               candidates[index].seconds - previous.seconds < limit {
                cost += Self.warningCost
            }

            return [(cost, -1), (Self.unreachableCost, -1)]
        }
    }

    private func _footMoves(_ moves: [Move],
                            foot: HarpPedals.Foot) -> [Move] {
        moves.filter { HarpPedals.Foot.foot(for: $0.letter) == foot }
            .sorted { ($0.upper, $0.lower) < ($1.upper, $1.lower) }
    }

    //
    // Whether moving `letter`'s pedal at a candidate would bend a gut or nylon string of that
    // letter still ringing, as the checks judge it: its last attack before then is under its ring
    // time earlier, the first notes at or after then don't replay it, and no muffle damps it
    // between.
    //
    private func _gutRings(_ letter: Pitch.Letter,
                           at candidate: Int) -> Bool {
        let after = timeline.nextNotes[candidate]
        var seen: Set<HarpString> = []

        for index in notes[..<after].indices.reversed() {
            guard timeline.lastGutRingEnd(at: index) > candidate
            else { break }

            guard startPitches[index].letter == letter
            else { continue }

            let string = HarpString(startPitches[index])

            let register = rules.register(of: string)

            guard register != .wire,
                  seen.insert(string).inserted,
                  timeline.ringEnd(at: index, in: register) > candidate
            else { continue }

            if !_replays(string, from: after),
               !muffles.damps(string, after: noteSeconds[index], through: candidates[candidate].seconds, wireStringTop: rules.wireStringTop) {
                return true
            }
        }

        return false
    }

    //
    // The step for `move` after that for `previousMove`. A state follows the cheapest of those at
    // or before its candidate, with a warning for one too soon before it, and at the highest cost
    // for one that shares it.
    //
    private func _nextStep(_ move: Move,
                           window: [Int],
                           after previousStep: Step,
                           previousMove: Move,
                           previousWindow: [Int]) -> Step {
        let tooSoonStarts = previousMove.letter == move.letter ? timeline.samePedalStarts : timeline.tooSoonStarts
        var step: Step = []

        //
        // The states before `far` are far enough before the candidate to cost nothing; `farBest` is
        // the cheapest of them.
        //
        var far = 0
        var farBest = (cost: Self.unreachableCost, state: -1)

        for index in window {
            let placementCost = _placementCost(move, at: index)

            while far < previousWindow.count,
                  previousWindow[far] < min(index, tooSoonStarts[index]) {
                let cheapest = Self._cheapest(previousStep, positions: far..<(far + 1))

                farBest = cheapest.cost <= farBest.cost ? cheapest : farBest
                far += 1
            }

            let near = previousWindow[far...].partitioningIndex { $0 >= index }
            var alone = farBest

            if near > far {
                let cheapest = Self._cheapest(previousStep, positions: far..<near)

                if cheapest.cost + Self.warningCost <= alone.cost {
                    alone = (cheapest.cost + Self.warningCost, cheapest.state)
                }
            }

            var shared = (cost: Self.unreachableCost, state: -1)

            if near < previousWindow.count,
               previousWindow[near] == index {
                let cheapest = Self._cheapest(previousStep, positions: near..<(near + 1))

                shared = (cheapest.cost + Self.impossibleCost, cheapest.state)
            }

            if min(alone.cost, shared.cost) >= Self.unreachableCost {
                //
                // No earlier candidate for the move before: take its last, out of order.
                //
                let last = Self._cheapest(previousStep, positions: (previousWindow.count - 1)..<previousWindow.count)

                alone = (last.cost + Self.impossibleCost, last.state)
            }

            step.append((min(alone.cost + placementCost, Self.unreachableCost), alone.state))
            step.append((min(shared.cost + placementCost, Self.unreachableCost), shared.state))
        }

        return step
    }

    //
    // The cost of a move at a candidate, by itself: away from the affected note, off the beat,
    // or while a string of its letter still rings.
    //
    private func _placementCost(_ move: Move,
                                at index: Int) -> Int {
        var cost = candidates[index].time == move.upper ? 0 : Self.notAtAffectedNoteCost

        cost -= candidateScores[index]

        if _wireRings(move.letter, at: index) {
            cost += Self.warningCost
        }

        if _gutRings(move.letter, at: index) {
            cost += Self.gutRingCost
        }

        return cost
    }

    //
    // Whether the first notes from `index` on, those attacking together, play `string`.
    //
    private func _replays(_ string: HarpString,
                          from index: Int) -> Bool {
        notes[index...].indices
            .prefix { notes[$0].note.attack == notes[index].note.attack }
            .contains { HarpString(startPitches[$0]) == string }
    }

    //
    // The candidate (by index) for each of one foot's moves, in window order: a dynamic program
    // over the moves, each at or after the one before, minimizing the placement costs and the
    // costs between consecutive moves. Equal costs go to the later candidate.
    //
    private func _schedule(_ moves: [Move],
                           foot: HarpPedals.Foot) -> Schedule {
        guard !moves.isEmpty
        else { return ([], 0) }

        let windows = moves.map { move in
            let indices = _candidates(move)

            return indices.isEmpty ? [candidates.lastIndex { $0.time <= move.upper } ?? 0] : indices
        }
        var steps = [_firstStep(moves[0], window: windows[0], foot: foot)]

        for index in moves.indices.dropFirst() {
            steps.append(_nextStep(moves[index],
                                   window: windows[index],
                                   after: steps[index - 1],
                                   previousMove: moves[index - 1],
                                   previousWindow: windows[index - 1]))
        }

        var (cost, state) = Self._cheapest(steps[steps.count - 1], positions: windows[windows.count - 1].indices)
        var result: [Int] = []

        for index in moves.indices.reversed() {
            result.append(windows[index][state / 2])
            state = steps[index][state].previous
        }

        return (result.reversed(), cost)
    }

    //
    // Whether moving `letter`'s pedal at a candidate would buzz against a wire string of that
    // letter still ringing, as the checks judge it: its last attack before then is under
    // `wireRingTime` earlier, the first notes at or after then don't replay it, and no muffle damps
    // it between.
    //
    private func _wireRings(_ letter: Pitch.Letter,
                            at candidate: Int) -> Bool {
        let after = timeline.nextNotes[candidate]
        let wireTop = HarpString(rules.wireStringTop)

        for index in notes[..<after].indices.reversed() {
            guard timeline.wireRingEnds[index] > candidate
            else { break }

            guard startPitches[index].letter == letter
            else { continue }

            let string = HarpString(startPitches[index])

            guard string <= wireTop
            else { continue }

            return !_replays(string, from: after)
                && !muffles.damps(string, after: noteSeconds[index], through: candidates[candidate].seconds, wireStringTop: rules.wireStringTop)
        }

        return false
    }
}
