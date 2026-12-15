// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Part {

    // MARK: Internal Instance Methods

    //
    // This part with every table, its strands' own included, trimmed to what's in force within
    // `span` (see each table's `trimmed(to:)`), so that notes within `span` play as they did. The
    // notes are left as they are.
    //
    internal func trimmingTables(to span: ClosedRange<TimeType>) -> Self {
        var part = self

        part.dynamicMap = dynamicMap.trimmed(to: span)
        part.harpMuffles = harpMuffles.trimmed(to: span)
        part.harpPedals = harpPedals.trimmed(to: span)
        part.instrumentTable = instrumentTable.trimmed(to: span)
        part.markTable = markTable.trimmed(to: span)
        part.panMap = panMap.trimmed(to: span)
        part.pedals = pedals.mapValues { $0.trimmed(to: span) }

        for index in part.strands.indices {
            part.strands[index].dynamicMap = strands[index].dynamicMap?.trimmed(to: span)
            part.strands[index].instrumentTable = strands[index].instrumentTable?.trimmed(to: span)
        }

        return part
    }
}
