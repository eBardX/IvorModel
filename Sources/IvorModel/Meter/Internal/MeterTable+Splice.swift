// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming

extension MeterTable {

    // MARK: Internal Instance Methods

    //
    // Gives `range` the bars `other` has over a stretch of the same length that begins at `start`,
    // and goes back to this table's own after it.
    //
    // An entry always begins a bar, so the new bars begin at the first barline `other` has in the
    // stretch, cutting short the bar of this table they land in; this table's own bars run up to
    // there. Only at time 0 can they begin partway through a bar, which becomes the pickup. They
    // run on past the range to this table's next barline, so that every barline from there on
    // stays where it was. A free meter has no beats to misplace, so it begins, and this table's
    // resumes, right at the range's ends.
    //
    // If `other` has no barline in the stretch, nothing changes. If this table has no meter after
    // the range, the last new one carries on.
    //
    internal mutating func replaceEntries(within range: Range<ScoreTime>,
                                          with other: Self,
                                          from start: ScoreTime) {
        let length = range.upperBound - range.lowerBound

        guard let arriving = other._excerpt(start..<(start + length),
                                            landingAt: range.lowerBound),
              let first = arriving.entries.first
        else { return }

        var result = Self(entries: entries.filter { $0.scoreTime < first.scoreTime },
                          pickup: first.scoreTime == .zero ? arriving.pickup : pickup)

        if first.extras != nil || !result._continues(first, at: first.scoreTime) {
            result.entries.append(first)
        }

        result.entries += arriving.entries.dropFirst()

        let upper = range.upperBound
        let resumption = _isFree(at: upper) ? upper : _firstBarline(atOrAfter: upper)

        if let resumption {
            if entryIndex(at: resumption) == nil,
               let entry = governingEntry(at: resumption),
               !result._continues(entry, at: resumption) {
                result.entries.append(StoredEntry(scoreTime: resumption,
                                                  meter: entry.meter,
                                                  customPulse: entry.customPulse,
                                                  extras: nil))
            }

            result.entries += entries.filter { $0.scoreTime >= resumption }
        }

        result.normalizePickup()
        result.hasExtras = Self.hasExtras(in: result.entries)

        self = result
    }

    // MARK: Private Instance Methods

    //
    // Whether the bars in effect at `scoreTime` go on as they would from an entry there with
    // the meter and pulse of `entry`.
    //
    private func _continues(_ entry: StoredEntry,
                            at scoreTime: ScoreTime) -> Bool {
        guard let current = governingEntry(at: scoreTime)
        else { return false }

        return current.meter == entry.meter
            && current.customPulse == entry.customPulse
            && (entry.meter.isFree || isBarline(scoreTime))
    }

    //
    // The entries that give the bars of this table within `range`, moved so that its start lands
    // on `start`, with new identities, and the pickup they need if they land at time 0. `nil` if
    // no bar can begin within the range.
    //
    private func _excerpt(_ range: Range<ScoreTime>,
                          landingAt start: ScoreTime) -> (entries: [StoredEntry], pickup: ScoreDuration)? {
        let lower = range.lowerBound
        let barline = _firstBarline(atOrAfter: lower)
        let first: ScoreTime
        var pickup = ScoreDuration.zero

        if _isFree(at: lower) {
            first = lower
        } else if start == .zero,
                  meter(at: lower) != nil,
                  let barline {
            first = lower
            pickup = barline - lower
        } else if let barline,
                  barline < range.upperBound {
            first = barline
        } else {
            return nil
        }

        guard let entry = governingEntry(at: first)
        else { return nil }

        let opening = StoredEntry(scoreTime: start + (first - lower),
                                  meter: entry.meter,
                                  customPulse: entry.customPulse,
                                  extras: entry.scoreTime == first ? entry.extras : nil)
        let rest = entries
            .filter { $0.scoreTime > first && $0.scoreTime < range.upperBound }
            .map { StoredEntry(scoreTime: start + ($0.scoreTime - lower),
                               meter: $0.meter,
                               customPulse: $0.customPulse,
                               extras: $0.extras)
            }

        return ([opening] + rest, pickup)
    }

    //
    // The first barline at or after `scoreTime`. The start of a pickup isn't one, though an entry
    // is there.
    //
    private func _firstBarline(atOrAfter scoreTime: ScoreTime) -> ScoreTime? {
        if !pickup.isZero,
           scoreTime < .zero + pickup {
            return .zero + pickup
        }

        return isBarline(scoreTime) ? scoreTime : nextBarline(after: scoreTime)
    }

    private func _isFree(at scoreTime: ScoreTime) -> Bool {
        guard let meter = meter(at: scoreTime)
        else { return false }

        return meter.barLength == nil
    }
}
