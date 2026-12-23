// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiTools

extension KeyTable {

    // MARK: Internal Type Methods

    internal static func hasExtras(in entries: [StoredEntry]) -> Bool {
        entries.contains { $0.extras != nil }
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
    // The index of the entry in effect at `time`: the last at or before it.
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
    // rendering retimes it. The entries keep their identities, keys and extras. `transform`
    // shouldn't reorder times; if it brings two entries to one time, the later one is kept, since
    // its key is the one in effect from there.
    //
    internal func mapTimes<NewTimeType: TimeProtocol>(_ transform: (TimeType) -> NewTimeType) -> KeyTable<NewTimeType> {
        var newEntries: [KeyTable<NewTimeType>.StoredEntry] = []

        for entry in entries {
            let newEntry = KeyTable<NewTimeType>.StoredEntry(entryID: entry.entryID,
                                                             time: transform(entry.time),
                                                             key: entry.key,
                                                             extras: entry.extras)

            if newEntries.last?.time == newEntry.time {
                newEntries[newEntries.count - 1] = newEntry
            } else {
                newEntries.append(newEntry)
            }
        }

        return KeyTable<NewTimeType>(entries: newEntries)
    }
}
