// © 2025–2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

extension DynamicMap {

    // MARK: Internal Type Methods

    //
    // Keeps the first occurrence of each exact duplicate (same time, dynamic level,
    // and extras — `StoredEntry`'s own `==` already excludes identity) and drops the
    // rest, matching the rule `insert(time:dynamic:extras:)` applies to a live
    // dynamic map.
    //
    internal static func deduplicated(_ entries: [StoredEntry]) -> [StoredEntry] {
        var result: [StoredEntry] = []

        for entry in entries where !result.contains(entry) {
            result.append(entry)
        }

        return result
    }

    internal static func hasExtras(in entries: [StoredEntry]) -> Bool {
        entries.contains { $0.extras != nil }
    }

    // MARK: Internal Instance Methods

    internal func firstIndex(entryID: EntryID) -> Int? {
        entries.firstIndex { $0.entryID == entryID }
    }

    //
    // Entries are sorted by time, so only the run of entries at `time` can match.
    //
    internal func firstIndex(time: TimeType,
                             dynamic: Dynamic,
                             extras: Extras?) -> Int? {
        let start = entries.partitioningIndex { time <= $0.time }

        return entries[start...].prefix { $0.time == time }.firstIndex {
            (dynamic, extras) == ($0.dynamic, $0.extras)
        }
    }

    internal func insertionIndex(for time: TimeType) -> Int {
        entries.partitioningIndex { time < $0.time }
    }

    //
    // The part of this dynamic map that shapes `span`: its entries within it, with the dynamic in
    // force at either edge made an entry where there isn't one, interpolated if a ramp is cut
    // there, so that every dynamic within `span` is as it was. The exception is a falling ramp
    // already under way at the start, which becomes a fresh one from the level there to the ramp's
    // end: close to the original, but not identical. An empty map stays empty.
    //
    internal func trimmed(to span: ClosedRange<TimeType>) -> Self {
        var trimmed = entries.filter { span.contains($0.time) }

        if let first = entries.first,
           first.time < span.lowerBound || trimmed.isEmpty,
           trimmed.first?.time != span.lowerBound {
            trimmed.insert(StoredEntry(time: span.lowerBound,
                                       dynamic: self[span.lowerBound],
                                       extras: nil),
                           at: trimmed.startIndex)
        }

        if let last = entries.last,
           last.time > span.upperBound,
           let lastKept = trimmed.last,
           lastKept.time != span.upperBound,
           lastKept.dynamic != self[span.upperBound] {
            trimmed.append(StoredEntry(time: span.upperBound,
                                       dynamic: self[span.upperBound],
                                       extras: nil))
        }

        return Self(entries: trimmed)
    }
}
