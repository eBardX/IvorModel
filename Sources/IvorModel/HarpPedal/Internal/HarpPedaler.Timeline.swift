// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import XestiNumbers

extension HarpPedaler {

    // MARK: Internal Nested Types

    //
    // How a part's notes and the candidates for its pedal moves lie in time, by index into each. The
    // spelling doesn't change any of it, so it's worked out once: the times are exact fractions,
    // too slow to compare again for every spelling tried.
    //
    internal struct Timeline {

        // MARK: Internal Initializers

        //
        // `candidateSeconds` and `noteSeconds` are in time order.
        //
        internal init(candidateSeconds: [Number],
                      noteSeconds: [Number],
                      rules: HarpPedalRules) {
            let changeTime = rules.changeTime.duration.numberValue
            let gutRingTime = rules.gutRingTime.duration.numberValue
            let samePedalTime = rules.samePedalTime.duration.numberValue
            let wireRingTime = rules.wireRingTime.duration.numberValue

            func ringEnds(_ ringTime: Number) -> [Int] {
                noteSeconds.map { attack in candidateSeconds.partitioningIndex { $0 - attack >= ringTime } }
            }

            func tooSoonStarts(_ limit: Number) -> [Int] {
                candidateSeconds.map { seconds in candidateSeconds.partitioningIndex { seconds - $0 < limit } }
            }

            self.gutRingEnds = ringEnds(gutRingTime)
            self.nextNotes = candidateSeconds.map { seconds in noteSeconds.partitioningIndex { $0 >= seconds } }
            self.samePedalStarts = tooSoonStarts(samePedalTime)
            self.tooSoonStarts = tooSoonStarts(changeTime)
            self.wireRingEnds = ringEnds(wireRingTime)
        }

        // MARK: Internal Instance Properties

        //
        // For each note, the first candidate by which it has rung long enough on a gut or nylon
        // string.
        //
        internal let gutRingEnds: [Int]

        //
        // For each candidate, the first note at or after it.
        //
        internal let nextNotes: [Int]

        //
        // For each candidate, the first one that a foot's change there would come too soon after: the
        // same pedal's change, and any.
        //
        internal let samePedalStarts: [Int]
        internal let tooSoonStarts: [Int]

        //
        // For each note, the first candidate by which it has rung long enough on a wire string.
        //
        internal let wireRingEnds: [Int]
    }
}
