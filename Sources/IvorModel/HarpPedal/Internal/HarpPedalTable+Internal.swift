// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiTools

extension HarpPedalTable {

    // MARK: Internal Type Methods

    internal static func hasExtras(in entries: [StoredEntry]) -> Bool {
        entries.contains { $0.extras != nil }
    }

    //
    // `entries` sorted by time, with one entry per time: of several at one time, only the last
    // in `entries`' order is kept, since its setting is the one in force from then on. The sort
    // is stable, so entries keep their relative order otherwise.
    //
    internal static func resolved(_ entries: [StoredEntry]) -> [StoredEntry] {
        let sorted = entries.enumerated()
            .sorted { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) }
            .map(\.element)

        var result: [StoredEntry] = []

        for entry in sorted {
            if let last = result.last,
               last.time == entry.time {
                result[result.count - 1] = entry
            } else {
                result.append(entry)
            }
        }

        return result
    }

    // MARK: Internal Instance Methods

    internal func entryIndex(at time: TimeType) -> Int? {
        let index = entries.partitioningIndex { time <= $0.time }

        return index < entries.endIndex && entries[index].time == time ? index : nil
    }

    internal func firstIndex(entryID: EntryID) -> Int? {
        entries.firstIndex { $0.entryID == entryID }
    }

    //
    // The index of the entry in force at `time`: the last at or before it.
    //
    internal func governingIndex(at time: TimeType) -> Int? {
        let index = entries.partitioningIndex { time < $0.time }

        return index > entries.startIndex ? index - 1 : nil
    }

    internal func insertionIndex(for time: TimeType) -> Int {
        entries.partitioningIndex { time < $0.time }
    }

    //
    // This table with every entry's time converted, as between score and wall time, or as
    // rendering retimes it. The entries keep their identities, settings and extras, so an entry
    // of a rendered table can be traced to the one written. `transform` shouldn't reorder times;
    // if it brings two entries to one time, the later one is kept.
    //
    internal func mapTimes<NewTimeType: TimeProtocol>(_ transform: (TimeType) -> NewTimeType) -> HarpPedalTable<NewTimeType> {
        HarpPedalTable<NewTimeType>(entries: HarpPedalTable<NewTimeType>.resolved(entries.map { entry in
            HarpPedalTable<NewTimeType>.StoredEntry(entryID: entry.entryID,
                                                    time: transform(entry.time),
                                                    pedals: entry.pedals,
                                                    extras: entry.extras)
        }))
    }

    //
    // The part of this table in force within `span`: its entries within it, after one at its start
    // for the setting in force there, if there is one and no entry is at that time.
    //
    internal func trimmed(to span: ClosedRange<TimeType>) -> Self {
        var trimmed = entries.filter { span.contains($0.time) }

        if trimmed.first?.time != span.lowerBound,
           let index = governingIndex(at: span.lowerBound) {
            trimmed.insert(StoredEntry(time: span.lowerBound,
                                       pedals: entries[index].pedals,
                                       extras: entries[index].extras),
                           at: trimmed.startIndex)
        }

        return Self(entries: trimmed)
    }
}
