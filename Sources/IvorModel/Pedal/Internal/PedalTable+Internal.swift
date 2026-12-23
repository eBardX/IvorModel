// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiTools

extension PedalTable {

    // MARK: Internal Type Methods

    //
    // Drops each entry identical to the one just before it (same time, level, and extras —
    // `StoredEntry`'s own `==` already excludes identity), matching the rule
    // `insert(time:level:extras:)` applies to a live pedal table. Only neighbors fold: in Down, Up,
    // Down at one time, the second Down is what puts the pedal back down.
    //
    internal static func deduplicated(_ entries: [StoredEntry]) -> [StoredEntry] {
        var result: [StoredEntry] = []

        for entry in entries where result.last != entry {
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

    internal func insertionIndex(for time: TimeType) -> Int {
        entries.partitioningIndex { time < $0.time }
    }

    //
    // This table with every entry's time converted, as between score and wall time. The entries
    // keep their order, levels and extras, so a re-pedal survives; `transform` must not reorder
    // times.
    //
    internal func mapTimes<NewTimeType: TimeProtocol>(_ transform: (TimeType) -> NewTimeType) -> PedalTable<NewTimeType> {
        PedalTable<NewTimeType>(entries: entries.map { entry in
            PedalTable<NewTimeType>.StoredEntry(time: transform(entry.time),
                                                level: entry.level,
                                                extras: entry.extras)
        })
    }

    //
    // The part of this table in force within `span`: its entries within it, after one at its start
    // for a level other than up in force there, if none is at that time. If the pedal isn't up at
    // the end of `span`, the entries that follow come too, through the first that lifts it fully,
    // so that it isn't left down.
    //
    internal func trimmed(to span: ClosedRange<TimeType>) -> Self {
        var trimmed = entries.filter { span.contains($0.time) }

        if trimmed.first?.time != span.lowerBound,
           let governing = entries.last(where: { $0.time < span.lowerBound }),
           governing.level != .up {
            trimmed.insert(StoredEntry(time: span.lowerBound,
                                       level: governing.level,
                                       extras: governing.extras),
                           at: trimmed.startIndex)
        }

        if self[span.upperBound] != .up {
            for entry in entries where entry.time > span.upperBound {
                trimmed.append(entry)

                if entry.level == .up {
                    break
                }
            }
        }

        return Self(entries: trimmed)
    }
}
