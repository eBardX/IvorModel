// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import XestiTools

extension HarpMuffleTable {

    // MARK: Internal Type Methods

    internal static func hasExtras(in entries: [StoredEntry]) -> Bool {
        entries.contains { $0.extras != nil }
    }

    //
    // `entries` sorted by time, stably, so entries at one time keep their order, with each entry
    // identical to the one just before it dropped (same time, muffle and extras; `StoredEntry`'s
    // own `==` excludes identity), the rule `insert(time:muffle:extras:)` applies to a live table.
    //
    internal static func resolved(_ entries: [StoredEntry]) -> [StoredEntry] {
        var result: [StoredEntry] = []

        for entry in entries.enumerated()
            .sorted(by: { ($0.element.time, $0.offset) < ($1.element.time, $1.offset) })
            .map(\.element) where result.last != entry {
            result.append(entry)
        }

        return result
    }

    // MARK: Internal Instance Methods

    internal func firstIndex(entryID: EntryID) -> Int? {
        entries.firstIndex { $0.entryID == entryID }
    }

    internal func insertionIndex(for time: TimeType) -> Int {
        entries.partitioningIndex { time < $0.time }
    }

    //
    // This table with each muffle's named strings mapped by `transform` (see
    // `HarpMuffle.mappingStrings(_:)`). A muffle whose strings can't all be mapped stays as it
    // was. The entries keep their identities and extras.
    //
    internal func mappingStrings(_ transform: (HarpString) -> HarpString?) -> Self {
        Self(entries: Self.resolved(entries.map { entry in
            StoredEntry(entryID: entry.entryID,
                        time: entry.time,
                        muffle: entry.muffle.mappingStrings(transform) ?? entry.muffle,
                        extras: entry.extras)
        }))
    }

    //
    // This table with every entry's time converted, as between score and wall time, or as
    // rendering retimes it. The entries keep their identities, muffles and extras, so an entry of
    // a rendered table can be traced to the one written. `transform` shouldn't reorder times.
    //
    internal func mapTimes<NewTimeType: TimeProtocol>(_ transform: (TimeType) -> NewTimeType) -> HarpMuffleTable<NewTimeType> {
        HarpMuffleTable<NewTimeType>(entries: HarpMuffleTable<NewTimeType>.resolved(entries.map { entry in
            HarpMuffleTable<NewTimeType>.StoredEntry(entryID: entry.entryID,
                                                     time: transform(entry.time),
                                                     muffle: entry.muffle,
                                                     extras: entry.extras)
        }))
    }

    //
    // This table's entries within `span`. A muffle is a moment, with nothing in force before or after
    // it, so the edges need no entries of their own.
    //
    internal func trimmed(to span: ClosedRange<TimeType>) -> Self {
        Self(entries: entries.filter { span.contains($0.time) })
    }
}
