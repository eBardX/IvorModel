// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

//
// The check for too little time to change instruments partway through a part.
//
extension Work {

    // MARK: Internal Instance Methods

    //
    // An issue for each change of instrument in `part` that its player has too little time for, at
    // the first note on the new instrument. The strands that follow the part's instrument table are
    // played together, and each strand with a table of its own apart. `seconds` measures the part's
    // times.
    //
    internal func changeTimeIssues<TimeType: TimeProtocol>(in part: Part<TimeType, some PitchProtocol>,
                                                           seconds: (TimeType) -> Number) -> [(time: TimeType, issue: PlayabilityIssue)] {
        let together = part.strands.filter { $0.instrumentTable == nil }
        let apart = part.strands.filter { $0.instrumentTable != nil }

        return ([together] + apart.map { [$0] }).flatMap {
            _changeTimeIssues(of: $0,
                              in: part,
                              seconds: seconds)
        }
    }

    // MARK: Private Type Properties

    //
    // How far short of the time needed a change may fall, in seconds, so that rounding times to
    // microseconds never makes an exact fit too short.
    //
    private static let changeTimeTolerance: Number = 1 / 1_000

    // MARK: Private Instance Methods

    //
    // The issues of `strands`, which follow one instrument table of `part`. Only the notes are
    // looked at, so an instrument the table names but nothing plays isn't a change.
    //
    private func _changeTimeIssues<TimeType: TimeProtocol,
                                   PitchType: PitchProtocol>(of strands: [Strand<TimeType, PitchType>],
                                                             in part: Part<TimeType, PitchType>,
                                                             seconds: (TimeType) -> Number) -> [(time: TimeType, issue: PlayabilityIssue)] {
        let notes = strands.flatMap { strand in strand.noteTable.map { (note: $0, strand: strand) } }
            .enumerated()
            .sorted { ($0.element.note.attack, $0.offset) < ($1.element.note.attack, $1.offset) }
            .map(\.element)
        var issues: [(time: TimeType, issue: PlayabilityIssue)] = []
        var held: (instrumentID: InstrumentID, release: Number)?

        for (note, strand) in notes {
            let instrumentID = instrumentID(in: part,
                                            strand: strand,
                                            at: note.attack)
            let release = seconds(note.release)

            guard let last = held, _isChange(from: last.instrumentID, to: instrumentID)
            else {
                held = (instrumentID, max(held?.release ?? release, release))
                continue
            }

            held = (instrumentID, release)

            let available = max(seconds(note.attack) - last.release, 0)
            let needed = instruments[instrumentID]?.profile.changeTime ?? instrumentChangeTime ?? Self.defaultInstrumentChangeTime

            guard available + Self.changeTimeTolerance < needed.duration.numberValue,
                  let availableTime = WallDuration(numberValue: available),
                  let time = WorkTime(note.attack)
            else { continue }

            issues.append((note.attack, PlayabilityIssue(kind: .tooLittleChangeTime(available: availableTime, needed: needed),
                                                         partID: part.partID,
                                                         time: time,
                                                         strandID: strand.strandID,
                                                         noteID: note.noteID,
                                                         instrumentID: instrumentID)))
        }

        return issues
    }

    //
    // Whether going from one definition to another means picking up another instrument. It doesn't
    // between two made from the same library or catalog instrument, such as a violin and a muted
    // violin, nor to or from one without a family, which needn't stand for a real instrument, nor
    // to a voice, which there's nothing to pick up for.
    //
    private func _isChange(from oldID: InstrumentID,
                           to newID: InstrumentID) -> Bool {
        guard oldID != newID,
              let old = instruments[oldID],
              let new = instruments[newID],
              old.profile.family != nil,
              let newFamily = new.profile.family,
              newFamily != .voice
        else { return false }

        if let libraryID = old.origin?.libraryID, libraryID == new.origin?.libraryID {
            return false
        }

        if let catalogID = old.origin?.catalogID, catalogID == new.origin?.catalogID {
            return false
        }

        return true
    }
}
