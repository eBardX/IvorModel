// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiNumbers

extension Renderer {

    // MARK: Internal Instance Methods

    //
    // Lightly rolls each chord a harp plays with no arpeggio sign, unless its part's rules want it
    // flat: three or more of `harpNoteIDs`' notes, at different pitches, that share an attack in one
    // part, in any of its strands. A chord with a sign on any of its notes, or under a bracket
    // (see `Extra.nonArpeggio`), is left alone.
    //
    // It always rolls up, with the first note on the beat, whatever the rules for marked rolls say.
    // Starting before the beat would put notes ahead of a pedal change or muffle there, which would
    // then cut their ringing off. Every note is held to its end, and a pitch in two strands starts
    // once.
    //
    internal mutating func rollHarpChords() {
        guard !harpNoteIDs.isEmpty
        else { return }

        for (moment, indices) in attacks {
            let chord = indices.filter { harpNoteIDs.contains(sources[$0].noteID) }
            let pitches = Set(chord.map { sources[$0].startPitch }).sorted()

            guard pitches.count >= Self.minimumHarpChordSize,
                  chord.allSatisfy({ sources[$0].ornamentation?.arpeggio == nil && sources[$0].extras?.nonArpeggioGroup == nil }),
                  case let .lightlyRolled(spread) = rules[moment.part].arpeggio?.harpChords ?? RenderingDefaults.harpChords
            else { continue }

            let perTone = _spread(chord,
                                  pitchCount: pitches.count,
                                  spread: spread,
                                  at: moment.time)

            for (position, pitch) in pitches.enumerated() {
                for tone in chord where sources[tone].startPitch == pitch {
                    starts[tone] += Number(position) * perTone
                }
            }
        }
    }

    // MARK: Private Type Properties

    //
    // Two notes are played together: Salzedo's rule was to roll all chords of more.
    //
    private static var minimumHarpChordSize: Int {
        3
    }

    // MARK: Private Instance Methods

    //
    // How far apart the chord's pitches start: as `spread` says, else a share of a marked roll's
    // default.
    //
    private func _spread(_ chord: [Int],
                         pitchCount: Int,
                         spread: ArpeggioRules.Spread?,
                         at attack: Number) -> Number {
        let shortest = chord.map { sources[$0].duration }.min() ?? 0

        guard let spread
        else {
            return RenderingDefaults.lightRollShare.numberValue * defaultRollSpread(shortest: shortest,
                                                                                    toneCount: pitchCount,
                                                                                    at: attack)
        }

        return rollSpread(spread,
                          shortest: shortest,
                          toneCount: pitchCount,
                          at: attack)
    }
}
