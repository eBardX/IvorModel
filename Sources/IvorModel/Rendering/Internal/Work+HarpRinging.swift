// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

extension Work {

    // MARK: Internal Instance Methods

    //
    // Lets a standard-pitch work's harp notes (see `harpNoteTest(for:)`) ring as a harp's strings
    // do (see `RenderingOptions.letsHarpStringsRing`). Each note's release
    // moves later, never earlier, to the first of: the next attack on its string, or of the same
    // sounding pitch on another string (a player sending both to one key couldn't hold them
    // apart); a muffle that damps its string after its attack; an entry after its attack that
    // moves its letter's pedal; and the end of its string's ring time from the part's rules
    // (see `HarpPedalRules.ringTime(of:)`). Times are measured in seconds, through the tempo map
    // in a score-time work. A note that rings on keeps how long it was held (see
    // `Extra.heldSeconds`). With `soundsHarmonics`, a harp note marked as a harmonic sounds an
    // octave above its string (see `soundHarpHarmonics()`, which goes after this).
    //
    internal mutating func letHarpStringsRing(soundsHarmonics: Bool = false) throws(Error) {
        switch content.cases {
        case let .standardScore(parts, tempoMap, _, _):
            let converter = TimeConverter(tempoMap: tempoMap)

            try _letHarpStringsRing(parts,
                                    soundsHarmonics: soundsHarmonics,
                                    seconds: { converter.wallTime(at: $0).numberValue },
                                    time: { WallTime(numberValue: $0).map(converter.scoreTime(at:)) })

        case let .standardWall(parts, _):
            try _letHarpStringsRing(parts,
                                    soundsHarmonics: soundsHarmonics,
                                    seconds: { $0.numberValue },
                                    time: { WallTime(numberValue: $0) })

        default:
            return
        }
    }

    // MARK: Private Type Methods

    //
    // The new release of each note of `part` that rings past its written release, by note ID.
    // `rings` says whether a strand's note attacking at a time is a harp note. Any other note
    // doesn't ring, and ends a ring only at the same sounding pitch from the same instrument
    // table, after a change of instrument: those two notes share a MIDI channel, where a strand
    // with its own table has another. `seconds` gives a time in seconds; `time` the time at a
    // number of seconds.
    //
    private static func _ringingReleases<TimeType: TimeProtocol>(of part: Part<TimeType, Pitch>,
                                                                 rules: HarpPedalRules,
                                                                 soundsHarmonics: Bool,
                                                                 rings: (Strand<TimeType, Pitch>, TimeType) -> Bool,
                                                                 seconds: (TimeType) -> Number,
                                                                 time: (Number) -> TimeType?) -> [NoteID: TimeType] {
        let notes = part.strands
            .flatMap { strand in
                strand.noteTable.map { note in
                    let rings = rings(strand, note.attack)

                    return (noteID: note.noteID,
                            attack: note.attack,
                            release: note.release,
                            pitch: note.startPitch,
                            semitones: note.startPitch.soundingSemitones + (soundsHarmonics && rings && note.extras?.isHarmonic == true ? 12 : 0),
                            rings: rings,
                            tableOwner: strand.instrumentTable == nil ? nil : strand.strandID)
                }
            }
            .sorted { $0.attack < $1.attack }
        var releases: [NoteID: TimeType] = [:]

        for (index, note) in notes.enumerated() where note.rings {
            let string = HarpString(note.pitch)
            let ringTime = rules.ringTime(of: string)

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

                let isSamePitch = next.semitones == note.semitones
                let endsRing = next.rings
                    ? isSamePitch || HarpString(next.pitch) == string
                    : isSamePitch && next.tableOwner == note.tableOwner

                if next.attack > note.attack, endsRing {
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
                                                                      soundsHarmonics: Bool,
                                                                      seconds: (TimeType) -> Number,
                                                                      time: (Number) -> TimeType?) throws(Error) {
        for part in parts {
            guard let isHarpNote = harpNoteTest(for: part)
            else { continue }

            let releases = Self._ringingReleases(of: part,
                                                 rules: harpPedalRules(partID: part.partID),
                                                 soundsHarmonics: soundsHarmonics,
                                                 rings: isHarpNote,
                                                 seconds: seconds,
                                                 time: time)

            guard !releases.isEmpty
            else { continue }

            _ = try modifyPart(part.partID, as: Part<TimeType, Pitch>.self) { part in
                for index in part.strands.indices {
                    part.strands[index].noteTable = part.strands[index].noteTable.releasing(at: releases) {
                        Extra(name: Extra.heldSeconds.name,
                              values: [.double((seconds($0.release) - seconds($0.attack)).doubleValue)])
                    }
                }
            }
        }
    }
}
