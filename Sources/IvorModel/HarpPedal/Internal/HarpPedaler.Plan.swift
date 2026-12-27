// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument

extension HarpPedaler {

    // MARK: Internal Nested Types

    //
    // A pedaling: the starting setting, each move with the candidate (by index) it falls at, what
    // the moves' places cost, and how many notes are left uncovered.
    //
    internal struct Plan {

        // MARK: Internal Instance Properties

        internal let cost: Int
        internal let moves: [(index: Int, move: Move)]
        internal let setting: HarpPedals
        internal let uncoveredCount: Int
    }
}

// MARK: -

extension HarpPedaler.Plan {

    // MARK: Internal Instance Properties

    //
    // The cost with the uncovered notes counted: each weighs as much as an impossible
    // combination.
    //
    internal var totalCost: Int {
        cost + HarpPedaler.impossibleCost * uncoveredCount
    }
}
