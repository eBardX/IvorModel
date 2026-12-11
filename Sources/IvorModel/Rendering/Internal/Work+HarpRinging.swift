// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Internal Instance Methods

    //
    // Lets each harp part's notes ring as a harp's strings do (see
    // `RenderingOptions.letsHarpStringsRing`): a harp part is one in standard pitch with harp
    // pedal entries or muffles, or that plays a pedal harp. Each note's release moves later, never
    // earlier, to the first of: the next attack on its string, or of the same sounding pitch on
    // another string (a player sending both to one key couldn't hold them apart); a muffle that
    // damps its string after its attack; an entry after its attack that moves its letter's pedal;
    // and the end of its string's ring time from the part's rules, `wireRingTime` for a bass wire
    // string and `gutRingTime` for any other. Times are measured in seconds, through the tempo
    // map in a beat work.
    //
    internal mutating func letHarpStringsRing() throws(Error) {
        switch content.cases {
        case let .standardBeat(parts, tempoMap, _, _):
            let converter = TimeConverter(tempoMap: tempoMap)

            try _letHarpStringsRing(parts,
                                    seconds: { converter.wallTime(at: $0).numberValue },
                                    time: { WallTime(numberValue: $0).map(converter.beatTime(at:)) })

        case let .standardWall(parts, _):
            try _letHarpStringsRing(parts,
                                    seconds: { $0.numberValue },
                                    time: { WallTime(numberValue: $0) })

        default:
            return
        }
    }

    // MARK: Private Type Methods

    //
    // The new release of each note of `part` that rings past its written release, by note ID.
    // `seconds` gives a time in seconds; `time` the time at a number of seconds.
    //
    private static func _ringingReleases<TimeType: TimeProtocol>(of part: Part<TimeType, Pitch>,
                                                                 rules: HarpPedalRules,
                                                                 seconds: (TimeType) -> Number,
                                                                 time: (Number) -> TimeType?) -> [NoteID: TimeType] {
        let notes = part.strands
            .flatMap { $0.noteTable.map { (noteID: $0.noteID, attack: $0.attack, release: $0.release, pitch: $0.startPitch) } }
            .sorted { $0.attack < $1.attack }
        let wireTop = HarpString(rules.wireStringTop)
        var releases: [NoteID: TimeType] = [:]

        for (index, note) in notes.enumerated() {
            let string = HarpString(note.pitch)
            let ringTime = string <= wireTop ? rules.wireRingTime : rules.gutRingTime

            guard var end = time(seconds(note.attack) + ringTime.duration.numberValue)
            else { continue }

            if let muffle = part.harpMuffles.first(where: { $0.time > note.attack && $0.muffle.covers(string, wireStringTop: rules.wireStringTop) }) {
                end = min(end, muffle.time)
            }

            if let position = part.harpPedals[note.attack]?[letter: string.letter],
               let change = part.harpPedals.first(where: { $0.time > note.attack && $0.pedals[letter: string.letter] != position }) {
                end = min(end, change.time)
            }

            for next in notes[(index + 1)...] {
                guard next.attack < end
                else { break }

                if next.attack > note.attack,
                   HarpString(next.pitch) == string || next.pitch.soundingSemitones == note.pitch.soundingSemitones {
                    end = next.attack
                    break
                }
            }

            if end > note.release {
                releases[note.noteID] = end
            }
        }

        return releases
    }

    // MARK: Private Instance Methods

    private mutating func _letHarpStringsRing<TimeType: TimeProtocol>(_ parts: [Part<TimeType, Pitch>],
                                                                      seconds: (TimeType) -> Number,
                                                                      time: (Number) -> TimeType?) throws(Error) {
        for part in parts where !part.harpPedals.isEmpty || !part.harpMuffles.isEmpty || playsPedalHarp(part.partID) {
            let releases = Self._ringingReleases(of: part,
                                                 rules: harpPedalRules(partID: part.partID),
                                                 seconds: seconds,
                                                 time: time)

            guard !releases.isEmpty
            else { continue }

            _ = try modifyPart(part.partID, as: Part<TimeType, Pitch>.self) { part in
                for index in part.strands.indices {
                    for note in part.strands[index].noteTable {
                        guard let release = releases[note.noteID],
                              let span = note.attack.duration(to: release)
                        else { continue }

                        part.strands[index].noteTable.moveDuration(noteID: note.noteID,
                                                                   to: span.duration)
                    }
                }
            }
        }
    }
}
