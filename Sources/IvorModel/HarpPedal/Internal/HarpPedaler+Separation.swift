// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

//
// What happens where the notes leave a foot no way but to move two pedals at once. Moving two
// adjacent pedals is very tricky and prone to error, and moving any others is impossible, so
// neither is ever written: notes are left uncovered instead, for the checks to report and the user
// to settle.
//
extension HarpPedaler {

    // MARK: Internal Instance Methods

    //
    // This pedaler with as few notes left uncovered as it takes for no foot to move two pedals at
    // once, as far as settling one such pair at a time finds them.
    //
    // A pair comes apart when one of its moves can fall earlier, without the last notes that need
    // the old position, or later (or not at all), without the first that need the new one. Each
    // pass leaves out whichever of those notes makes the rest cheapest, and always at least one, so
    // it ends.
    //
    internal func separated() -> Self {
        var result = self
        var plan = result.plan()

        while let pair = Self._firstPair(plan) {
            let requirements = result.requirements().met
            var best: (pedaler: Self, plan: Plan)?

            for move in pair {
                for noteIDs in Self._notesHolding(move, in: requirements) where !noteIDs.isEmpty {
                    var trial = result

                    trial.omittedNoteIDs.formUnion(noteIDs)

                    let trialPlan = trial.plan()

                    if best.map({ trialPlan.totalCost < $0.plan.totalCost }) ?? true {
                        best = (trial, trialPlan)
                    }
                }
            }

            guard let best
            else { break }

            result = best.pedaler
            plan = best.plan
        }

        return result
    }

    // MARK: Private Type Methods

    //
    // The moves of the earliest candidate where one foot makes more than one, or `nil` if there is
    // none.
    //
    private static func _firstPair(_ plan: Plan) -> [Move]? {
        var earliest: (index: Int, moves: [Move])?

        for foot in [HarpPedals.Foot.left, .right] {
            let moves = plan.moves.filter { HarpPedals.Foot.foot(for: $0.move.letter) == foot }

            for (index, group) in Dictionary(grouping: moves, by: \.index) where group.count > 1 {
                if earliest.map({ index < $0.index }) ?? true {
                    earliest = (index, group.map(\.move))
                }
            }
        }

        return earliest?.moves
    }

    //
    // The notes that keep a move from falling later, and those that keep it from falling earlier:
    // the first that need its new position, and the last that need its old one.
    //
    private static func _notesHolding(_ move: Move,
                                      in requirements: [Requirement]) -> [[NoteID]] {
        let needing = requirements.needing(move.letter)

        return [needing.filter { $0.time == move.upper && $0.position == move.position }.map(\.noteID),
                needing.filter { $0.time == move.lower && $0.position != move.position }.map(\.noteID)]
    }
}
