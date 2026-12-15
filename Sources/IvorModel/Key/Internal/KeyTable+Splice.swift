// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming

extension KeyTable {

    // MARK: Internal Instance Methods

    //
    // Gives `range`, moved by `offset`, the keys `other` has within `range` itself, including any
    // in effect at its start from an earlier entry, and goes back to this table's own key after
    // it, as `replaceEntries(within:with:)` does. Entries of `other` keep their extras, and get
    // new identities. If `other` has no key in the range, nothing changes.
    //
    // The range must still begin at or after time 0 once moved.
    //
    internal mutating func replaceEntries(within range: Range<TimeType>,
                                          of other: Self,
                                          movedBy offset: DirectedDuration<TimeType.DurationType>) {
        guard !range.isEmpty,
              other.entries.contains(where: { $0.time < range.upperBound }),
              let lower = range.lowerBound.moved(by: offset),
              let upper = range.upperBound.moved(by: offset)
        else { return }

        var arriving: [StoredEntry] = []

        if let index = other.governingIndex(at: range.lowerBound) {
            let entry = other.entries[index]
            let extras = entry.time == range.lowerBound ? entry.extras : nil

            if extras != nil || entries.last(where: { $0.time < lower })?.key != entry.key {
                arriving.append(StoredEntry(time: lower,
                                            key: entry.key,
                                            extras: extras))
            }
        }

        for entry in other.entries where entry.time > range.lowerBound && entry.time < range.upperBound {
            guard let time = entry.time.moved(by: offset)
            else { continue }

            arriving.append(StoredEntry(time: time,
                                        key: entry.key,
                                        extras: entry.extras))
        }

        replaceEntries(within: lower..<upper,
                       with: Self(entries: arriving))
    }
}
