// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming

private import IvorTuning

extension NoteTable {

    // MARK: Internal Instance Methods

    //
    // How far these notes have moved together from `original`, which they were copied from, or
    // `nil` if either has none.
    //
    // Notes may have been added, removed or changed since, the first ones included, so this is the
    // movement that brings the most of the original notes to these. A note counts once if its
    // attack and duration match, and again if its pitch is as far from the original's as most are,
    // since the notes may have been transposed too. No movement wins a tie.
    //
    // Only movements between the opening attacks of each are tried, besides none at all.
    //
    internal func movement(from original: Self) -> DirectedDuration<TimeType.DurationType>? {
        guard let first = notes.first,
              let originalFirst = original.notes.first
        else { return nil }

        let pitches = Dictionary(grouping: notes) { Place(attack: $0.attack, duration: $0.duration) }
            .mapValues { $0.map(\.startPitch) }

        func score(_ movement: DirectedDuration<TimeType.DurationType>) -> Int {
            var intervalCounts: [DirectedInterval<PitchType.IntervalType>: Int] = [:]
            var matchCount = 0

            for note in original.notes {
                guard let attack = note.attack.moved(by: movement),
                      let movedPitches = pitches[Place(attack: attack, duration: note.duration)]
                else { continue }

                matchCount += 1

                for pitch in movedPitches {
                    if let interval = note.startPitch.interval(to: pitch) {
                        intervalCounts[interval, default: 0] += 1
                    }
                }
            }

            return matchCount + (intervalCounts.values.max() ?? 0)
        }

        let movements = [first.attack.duration(to: first.attack)]
            + original.openingAttacks.map { $0.duration(to: first.attack) }
            + openingAttacks.dropFirst().map { originalFirst.attack.duration(to: $0) }

        var best: (movement: DirectedDuration<TimeType.DurationType>, score: Int)?

        for movement in movements.compactMap(\.self) {
            let score = score(movement)

            if best.map({ score > $0.score }) ?? true {
                best = (movement, score)
            }
        }

        return best?.movement
    }

    // MARK: Private Nested Types

    private struct Place: Hashable {
        fileprivate let attack: TimeType
        fileprivate let duration: TimeType.DurationType
    }

    // MARK: Private Instance Properties

    //
    // The first few attacks, each once: enough to find a movement though several opening notes have
    // been added or removed.
    //
    private var openingAttacks: [TimeType] {
        var attacks: [TimeType] = []

        for note in notes where attacks.last != note.attack {
            guard attacks.count < 8
            else { break }

            attacks.append(note.attack)
        }

        return attacks
    }
}
