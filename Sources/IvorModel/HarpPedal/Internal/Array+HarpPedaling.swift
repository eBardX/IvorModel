// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

extension Array {

    // MARK: Internal Instance Methods

    //
    // The position each requirement on `letter` needs, in time order; those at one time keep their
    // order.
    //
    internal func needing<TimeType>(_ letter: Pitch.Letter) -> [(noteID: NoteID, position: HarpPedals.Position, time: TimeType)]
        where Element == HarpPedaler<TimeType>.Requirement {
        enumerated()
            .compactMap { offset, requirement in requirement.positions[letter].map { (offset, requirement, $0) } }
            .sorted { ($0.1.time, $0.0) < ($1.1.time, $1.0) }
            .map { ($0.1.noteID, $0.2, $0.1.time) }
    }
}
