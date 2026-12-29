// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import XestiNumbers

extension HarpPedaler {

    // MARK: Internal Nested Types

    //
    // How a part's notes and the candidates for its pedal moves lie in time, by index into each.
    // The spelling doesn't change any of it, so it's worked out once: the times are exact
    // fractions, too slow to compare again for every spelling tried.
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
            let samePedalTime = rules.samePedalTime.duration.numberValue

            func ringEnds(_ register: HarpPedalRules.Register) -> [Int] {
                let ringTime = rules.ringTime(in: register).duration.numberValue

                return noteSeconds.map { attack in candidateSeconds.partitioningIndex { $0 - attack >= ringTime } }
            }

            func tooSoonStarts(_ limit: Number) -> [Int] {
                candidateSeconds.map { seconds in candidateSeconds.partitioningIndex { seconds - $0 < limit } }
            }

            self.highRingEnds = ringEnds(.high)
            self.midLowRingEnds = ringEnds(.midLow)
            self.midRingEnds = ringEnds(.mid)
            self.nextNotes = candidateSeconds.map { seconds in noteSeconds.partitioningIndex { $0 >= seconds } }
            self.samePedalStarts = tooSoonStarts(samePedalTime)
            self.tooSoonStarts = tooSoonStarts(changeTime)
            self.wireRingEnds = ringEnds(.wire)
        }

        // MARK: Internal Instance Properties

        //
        // For each note, the first candidate by which it has rung long enough on a string in each
        // register (see also `wireRingEnds`). Respelling a note can move it to another string, and
        // so to another register, so every note has them all.
        //
        internal let highRingEnds: [Int]
        internal let midLowRingEnds: [Int]
        internal let midRingEnds: [Int]

        //
        // For each candidate, the first note at or after it.
        //
        internal let nextNotes: [Int]

        //
        // For each candidate, the first one that a foot's change there would come too soon after:
        // the same pedal's change, and any.
        //
        internal let samePedalStarts: [Int]
        internal let tooSoonStarts: [Int]

        //
        // As `highRingEnds` and the others, on a wire string.
        //
        internal let wireRingEnds: [Int]
    }
}

// MARK: -

extension HarpPedaler.Timeline {

    // MARK: Internal Instance Methods

    //
    // The first candidate by which the note at `index` has rung long enough on any gut or nylon
    // string: the last of those registers' ends.
    //
    internal func lastGutRingEnd(at index: Int) -> Int {
        max(midLowRingEnds[index], midRingEnds[index], highRingEnds[index])
    }

    //
    // The first candidate by which the note at `index` has rung long enough on a string in
    // `register`.
    //
    internal func ringEnd(at index: Int,
                          in register: HarpPedalRules.Register) -> Int {
        switch register {
        case .high:
            highRingEnds[index]

        case .mid:
            midRingEnds[index]

        case .midLow:
            midLowRingEnds[index]

        case .wire:
            wireRingEnds[index]
        }
    }
}
