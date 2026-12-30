// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiNumbers
internal import XestiTools

extension MeterTable {

    // MARK: Internal Type Methods

    internal static func hasExtras(in entries: [StoredEntry]) -> Bool {
        entries.contains { $0.extras != nil }
    }

    //
    // Invariant 4: a pulse set by hand has beats, each with a length, that add up to the bar.
    //
    internal static func isValid(customPulse: [ScoreDuration]?,
                                 for meter: Meter) -> Bool {
        guard let customPulse
        else { return true }

        return !customPulse.contains(.zero) && customPulse.reduce(.zero, +) == meter.barLength
    }

    //
    // Invariants 2 and 3: a non-zero pickup needs a metered entry at 0, must be shorter than its
    // bar, and must end no later than the second entry.
    //
    internal static func isValid(pickup: ScoreDuration,
                                 for entries: [StoredEntry]) -> Bool {
        guard !pickup.isZero
        else { return true }

        guard let first = entries.first,
              first.scoreTime == .zero,
              let barLength = first.meter.barLength,
              pickup < barLength
        else { return false }

        guard entries.count > 1
        else { return true }

        return ScoreTime.zero + pickup <= entries[1].scoreTime
    }

    // MARK: Internal Instance Properties

    //
    // The entry that governs the pickup bar, bar 0, if there is one.
    //
    internal var pickupEntry: StoredEntry? {
        guard !pickup.isZero
        else { return nil }

        return entries.first
    }

    // MARK: Internal Instance Methods

    //
    // The entry in effect at `scoreTime` and the distance from the start of the bar that contains
    // it, or `nil` before the first entry. The pickup bar counts as the tail of a full bar, so a
    // time in it is as far from the bar's start as it would be in a full bar. A free bar gives 0.
    //
    internal func barOffset(at scoreTime: ScoreTime) -> (entry: StoredEntry, offset: ScoreDuration)? {
        guard let index = governingIndex(at: scoreTime)
        else { return nil }

        let entry = entries[index]

        guard let barLength = entry.meter.barLength
        else { return (entry, .zero) }

        if index == 0,
           pickupEntry != nil,
           scoreTime < .zero + pickup {
            return (entry, barLength - pickup + (scoreTime - .zero))
        }

        let span = spans()[index]

        return (entry, scoreTime - span.barStart(span.barNumber(containing: scoreTime)))
    }

    //
    // Every bar overlapping `range`, each with the index of the entry that governs it.
    //
    internal func barsWithEntryIndex(overlapping range: Range<ScoreTime>) -> [(bar: Bar, entryIndex: Int)] {
        guard !range.isEmpty
        else { return [] }

        var result: [(bar: Bar, entryIndex: Int)] = []

        if let entry = pickupEntry,
           let barLength = entry.meter.barLength,
           range.lowerBound < .zero + pickup {
            let shift = barLength - pickup
            let beatStarts = Meter.beatOffsets(of: entry.pulse)
                .filter { $0 >= shift }
                .map { ScoreTime.zero + ($0 - shift) }

            result.append((Bar(number: 0,
                               range: .zero..<(.zero + pickup),
                               meter: entry.meter,
                               pulse: entry.pulse,
                               isPickup: true,
                               isShort: false,
                               beatStarts: beatStarts), 0))
        }

        for span in spans() {
            if let end = span.end, end <= range.lowerBound {
                continue
            }

            if span.start >= range.upperBound {
                break
            }

            if span.barCount == 0 {
                continue
            }

            guard let barLength = span.meter.barLength
            else {
                result.append((Bar(number: span.firstBarNumber,
                                   range: span.start..<(span.end ?? range.upperBound),
                                   meter: span.meter,
                                   pulse: span.pulse,
                                   isPickup: false,
                                   isShort: false,
                                   beatStarts: []), span.entryIndex))
                continue
            }

            var number = span.barNumber(containing: Swift.max(range.lowerBound, span.start))

            while span.contains(barNumber: number) {
                let barStart = span.barStart(number)

                guard barStart < range.upperBound,
                      let barEnd = span.barEnd(number)
                else { break }

                let beatStarts = Meter.beatOffsets(of: span.pulse)
                    .map { barStart + $0 }
                    .filter { $0 < barEnd }

                result.append((Bar(number: number,
                                   range: barStart..<barEnd,
                                   meter: span.meter,
                                   pulse: span.pulse,
                                   isPickup: false,
                                   isShort: barEnd - barStart < barLength,
                                   beatStarts: beatStarts), span.entryIndex))

                number += 1
            }
        }

        return result
    }

    internal func entryIndex(at scoreTime: ScoreTime) -> Int? {
        let index = entries.partitioningIndex { scoreTime <= $0.scoreTime }

        return index < entries.endIndex && entries[index].scoreTime == scoreTime ? index : nil
    }

    internal func firstIndex(entryID: EntryID) -> Int? {
        entries.firstIndex { $0.entryID == entryID }
    }

    //
    // The entry in effect at `scoreTime`: the last at or before it.
    //
    internal func governingEntry(at scoreTime: ScoreTime) -> StoredEntry? {
        governingIndex(at: scoreTime).map { entries[$0] }
    }

    //
    // The index of the entry in effect at `scoreTime`: the last at or before it.
    //
    internal func governingIndex(at scoreTime: ScoreTime) -> Int? {
        let index = entries.partitioningIndex { scoreTime < $0.scoreTime }

        return index > entries.startIndex ? index - 1 : nil
    }

    internal func insertionIndex(for scoreTime: ScoreTime) -> Int {
        entries.partitioningIndex { scoreTime < $0.scoreTime }
    }

    //
    // Whether the grid draws a barline at `scoreTime`: an entry, the end of the pickup bar, or a
    // bar start within a span. Nothing before the first entry is a barline.
    //
    internal func isBarline(_ scoreTime: ScoreTime) -> Bool {
        guard let index = governingIndex(at: scoreTime)
        else { return false }

        if entries[index].scoreTime == scoreTime {
            return true
        }

        let span = spans()[index]

        guard scoreTime >= span.start
        else { return false }

       // inside the pickup bar

        return span.isOnBarline(scoreTime)
    }

    //
    // The first barline the grid draws after `scoreTime`, or `nil` if there's none (inside the
    // free bar that runs on for ever, or before the first entry).
    //
    internal func nextBarline(after scoreTime: ScoreTime) -> ScoreTime? {
        guard let index = governingIndex(at: scoreTime)
        else { return entries.first?.scoreTime }

        let span = spans()[index]

        guard scoreTime >= span.start
        else { return span.start }

  // inside the pickup bar

        return span.barEnd(span.barNumber(containing: scoreTime))
    }

    //
    // Restores invariants 2 and 3 after a transform: a pickup that the entry at 0 can no longer
    // hold is dropped (or wrapped to its bar length), and one that runs past the second entry is
    // shortened to end there.
    //
    internal mutating func normalizePickup() {
        guard !pickup.isZero
        else { return }

        guard let first = entries.first,
              first.scoreTime == .zero,
              let barLength = first.meter.barLength
        else { pickup = .zero; return }

        if pickup >= barLength {
            pickup = Meter.remainder(pickup, barLength)
        }

        if entries.count > 1,
           entries[1].scoreTime < .zero + pickup {
            pickup = entries[1].scoreTime - .zero
        }
    }

    //
    // The span of each entry, in order, with their bars numbered.
    //
    internal func spans() -> [Span] {
        var result: [Span] = []
        var number = 1

        for (index, entry) in entries.enumerated() {
            let end = index + 1 < entries.count ? entries[index + 1].scoreTime : nil
            let start = index == 0 && entry.scoreTime == .zero ? .zero + pickup : entry.scoreTime
            let barCount: Int? = if let end {
                if let barLength = entry.meter.barLength {
                    ceiling((end - start).numberValue / barLength.numberValue).exact.intValue
                } else {
                    1
                }
            } else {
                nil
            }

            result.append(Span(barCount: barCount,
                               customPulse: entry.customPulse,
                               end: end,
                               entryIndex: index,
                               firstBarNumber: number,
                               meter: entry.meter,
                               start: start))

            number += barCount ?? 0
        }

        return result
    }
}
