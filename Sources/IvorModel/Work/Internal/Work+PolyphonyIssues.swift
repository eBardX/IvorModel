// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

//
// The check for more notes at once than a part's players can sound.
//
extension Work {

    // MARK: Internal Instance Methods

    //
    // An issue for each attack in `part` at which more different pitches sound, as written, than
    // its players can sound on their instrument, at the first note attacked there. `seconds`
    // measures the part's times. A section, and an instrument without a limit, aren't checked.
    //
    internal func polyphonyIssues<TimeType: TimeProtocol,
                                  PitchType: PitchProtocol>(in part: Part<TimeType, PitchType>,
                                                            seconds: (TimeType) -> Number) -> [(time: TimeType, issue: PlayabilityIssue)] {
        guard let playerCount = part.players.count
        else { return [] }

        var instrumentIDs: [InstrumentID] = []
        var notes: [InstrumentID: [PolyphonyNote<TimeType, PitchType>]] = [:]

        for strand in part.strands {
            for note in strand.noteTable {
                let instrumentID = instrumentID(in: part,
                                                strand: strand,
                                                at: note.attack)

                guard instruments[instrumentID]?.profile.maximumPolyphony != nil
                else { continue }

                if notes[instrumentID] == nil {
                    instrumentIDs.append(instrumentID)
                }

                notes[instrumentID, default: []].append((note, strand.strandID, seconds(note.release)))
            }
        }

        return instrumentIDs.flatMap { instrumentID in
            guard let profile = instruments[instrumentID]?.profile,
                  let polyphony = profile.maximumPolyphony
            else { return [(time: TimeType, issue: PlayabilityIssue)]() }

            let limit = polyphony.uintValue.multipliedReportingOverflow(by: playerCount)

            return Self._crowdedAttacks(in: notes[instrumentID] ?? [],
                                        limit: limit.overflow ? .max : Int(clamping: limit.partialValue),
                                        breaksChords: profile.family == .bowedString,
                                        ringsOn: profile.isPedalHarp,
                                        seconds: seconds).compactMap { note, count, limit in
                guard let time = WorkTime(note.note.attack)
                else { return nil }

                return (note.note.attack, PlayabilityIssue(kind: .tooManyNotes(count: count, limit: limit),
                                                           partID: part.partID,
                                                           time: time,
                                                           strandID: note.strandID,
                                                           noteID: note.note.noteID,
                                                           instrumentID: instrumentID))
            }
        }
    }

    // MARK: Private Type Aliases

    //
    // A note as the check sees it, with its release in seconds.
    //
    private typealias PolyphonyNote<TimeType: TimeProtocol, PitchType: PitchProtocol> = (note: NoteTable<TimeType, PitchType>.Note,
                                                                                         strandID: StrandID,
                                                                                         release: Number)

    // MARK: Private Type Properties

    //
    // The strings of a bowed instrument, and so the most notes its player breaks a chord across.
    //
    private static let bowedStringCount = 4

    //
    // How long a note may sound past the next attack without counting there, in seconds: players
    // and performed MIDI overlap notes a little to join them.
    //
    private static let overlapTolerance: Number = 1 / 10

    // MARK: Private Type Methods

    //
    // The first note at each attack where more than `limit` of `notes`, all on one instrument,
    // sound, with how many do. With `ringsOn`, for a harp, whose strings sound on without the
    // fingers, only the notes attacked together are counted; for `breaksChords`, see
    // `_fingeredCount(of:limit:breaksChords:)`.
    //
    private static func _crowdedAttacks<TimeType: TimeProtocol,
                                        PitchType: PitchProtocol>(in notes: [PolyphonyNote<TimeType, PitchType>],
                                                                  limit: Int,
                                                                  breaksChords: Bool,
                                                                  ringsOn: Bool,
                                                                  seconds: (TimeType) -> Number) -> [(PolyphonyNote<TimeType, PitchType>, Int, Int)] {
        let ordered = notes.enumerated()
            .sorted { ($0.element.note.attack, $0.offset) < ($1.element.note.attack, $1.offset) }
            .map(\.element)
        var crowded: [(PolyphonyNote<TimeType, PitchType>, Int, Int)] = []
        var sounding: [PolyphonyNote<TimeType, PitchType>] = []
        var index = ordered.startIndex

        while index < ordered.endIndex {
            let first = ordered[index]
            let end = ordered[index...].firstIndex { $0.note.attack != first.note.attack } ?? ordered.endIndex

            if ringsOn {
                sounding.removeAll()
            } else {
                let latest = seconds(first.note.attack) + overlapTolerance

                sounding.removeAll { $0.release <= latest }
            }

            sounding += ordered[index..<end]

            let count = _fingeredCount(of: sounding,
                                       limit: limit,
                                       breaksChords: breaksChords)

            if count > limit {
                crowded.append((first, count, limit))
            }

            index = end
        }

        return crowded
    }

    //
    // How many different pitches the players hold among these notes. The notes of a marked roll
    // are played one after another, so together they count as no more than `limit`. With
    // `breaksChords`, for a bowed string, so do the notes of an unmarked chord of up to four:
    // its player breaks it across the strings without being told.
    //
    private static func _fingeredCount<TimeType: TimeProtocol,
                                       PitchType: PitchProtocol>(of notes: [PolyphonyNote<TimeType, PitchType>],
                                                                 limit: Int,
                                                                 breaksChords: Bool) -> Int {
        guard notes.count > limit
        else { return notes.count }

        var chords: [TimeType: Set<PitchType>] = [:]
        var rolls: [ArpeggioGroup: [TimeType: Set<PitchType>]] = [:]

        for (note, _, _) in notes {
            if let group = note.ornamentation?.arpeggio?.group {
                rolls[group, default: [:]][note.attack, default: []].insert(note.startPitch)
            } else {
                chords[note.attack, default: []].insert(note.startPitch)
            }
        }

        let broken = chords.filter { breaksChords && (limit + 1...max(limit + 1, bowedStringCount)).contains($0.value.count) }
        let pitches = chords.filter { broken[$0.key] == nil }.values.reduce(into: Set<PitchType>()) { $0.formUnion($1) }

        return (rolls.values.flatMap(\.values) + broken.values).reduce(pitches.count) { count, roll in
            count + min(roll.subtracting(pitches).count, limit)
        }
    }
}
