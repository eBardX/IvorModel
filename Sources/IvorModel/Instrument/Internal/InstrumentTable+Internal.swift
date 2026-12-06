// © 2025–2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiTools

extension InstrumentTable {

    // MARK: Internal Type Methods

    //
    // Keeps the first occurrence of each exact duplicate (same time, instrument,
    // and extras — `StoredEntry`'s own `==` already excludes identity) and drops the
    // rest, matching the rule `insert(time:instrumentID:extras:)` applies to a live
    // instrument table.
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
                             instrumentID: InstrumentID?,
                             extras: Extras?) -> Int? {
        let start = entries.partitioningIndex { time <= $0.time }

        return entries[start...].prefix { $0.time == time }.firstIndex {
            (instrumentID, extras) == ($0.instrumentID, $0.extras)
        }
    }

    internal func insertionIndex(for time: TimeType) -> Int {
        entries.partitioningIndex { time < $0.time }
    }

    //
    // Every instrument this table plays, each once, in order of first use, with its gaps played
    // by `defaultID`.
    //
    internal func instrumentIDs(resolvingGapsTo defaultID: InstrumentID) -> [InstrumentID] {
        var result: [InstrumentID] = []

        if entries.first.map({ $0.time > .zero }) ?? true {
            result.append(defaultID)
        }

        for entry in entries {
            let instrumentID = entry.instrumentID ?? defaultID

            if !result.contains(instrumentID) {
                result.append(instrumentID)
            }
        }

        return result
    }

    //
    // A copy with every entry that refers to `oldID` referring to `newID` instead. Entries that
    // become exact duplicates collapse, keeping the first, as `update(entryID:instrumentID:extras:)`
    // does.
    //
    internal func replacingInstrumentID(_ oldID: InstrumentID,
                                        with newID: InstrumentID?) -> Self {
        let replaced = entries.map { entry in
            guard entry.instrumentID == oldID
            else { return entry }

            return StoredEntry(entryID: entry.entryID,
                               time: entry.time,
                               instrumentID: newID,
                               extras: entry.extras)
        }

        return Self(entries: Self.deduplicated(replaced))
    }
}
