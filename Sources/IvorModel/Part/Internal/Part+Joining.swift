// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiTools

//
// What `Work`'s extract and join operations ask of a part.
//
extension Part {

    // MARK: Internal Instance Methods

    //
    // This part with the strand at `index` taken out, and a new part holding it: a copy of this
    // part's tables, rules and extras, with the strand's own instrument table and dynamic map,
    // if any, as its own. The strand keeps its ID and balance, and its notes their IDs; its
    // arpeggio groups are renumbered from 1. The new part takes the strand's name, or this
    // part's when the strand has none.
    //
    internal func extractingStrand(at index: Int) -> (remaining: Self, extracted: Self) {
        var remaining = self
        let strand = remaining.strands.remove(at: index)
        let extracted = Self(partID: PartID(),
                             name: strand.name.isEmpty ? name : strand.name,
                             strands: [Strand(strandID: strand.strandID,
                                              name: strand.name,
                                              noteTable: strand.noteTable,
                                              instrumentTable: nil,
                                              dynamicMap: nil,
                                              balance: strand.balance,
                                              extras: strand.extras)],
                             dynamicMap: strand.dynamicMap ?? dynamicMap,
                             instrumentTable: strand.instrumentTable ?? instrumentTable,
                             panMap: panMap,
                             pedals: pedals,
                             harpPedals: harpPedals,
                             harpMuffles: harpMuffles,
                             markTable: markTable,
                             interpretationRules: interpretationRules,
                             targetGrade: targetGrade,
                             players: players,
                             extras: extras)

        return (remaining, extracted.regroupingArpeggios(from: ArpeggioGroup(uintValue: 1).require()))
    }

    //
    // This part with `other`'s strands appended, in order, and the kinds of `other`'s tables
    // that were dropped. This part keeps its name, tables, rules and extras.
    //
    // - `other`'s dynamic map and instrument table become the own tables of its strands that
    //   have none, unless they're the same as this part's.
    // - `other`'s pan map, harp pedal and muffle tables, mark table and each pedal table are
    //   dropped if they're the same as this part's, or adopted if this part's is empty; otherwise
    //   this part's win, and the kind is reported as dropped (harp muffles as `.harpPedal`).
    // - `other`'s arpeggio groups are renumbered above this part's, so rolls from the two never
    //   meet.
    //
    internal func joining(_ other: Self) -> (part: Self, dropped: TransformTargets) {
        let other = other.regroupingArpeggios(from: unusedArpeggioGroup)
        let otherDynamics = Self._sameEntries(dynamicMap, other.dynamicMap) ? nil : other.dynamicMap
        let otherInstruments = Self._sameEntries(instrumentTable, other.instrumentTable) ? nil : other.instrumentTable
        var part = self
        var dropped: TransformTargets = []

        for var strand in other.strands {
            strand.dynamicMap = strand.dynamicMap ?? otherDynamics
            strand.instrumentTable = strand.instrumentTable ?? otherInstruments

            part.strands.append(strand)
        }

        part.panMap = Self._joined(panMap, other.panMap, kind: .pan, dropped: &dropped, same: Self._sameEntries)
        part.harpPedals = Self._joined(harpPedals, other.harpPedals, kind: .harpPedal, dropped: &dropped, same: Self._sameEntries)
        part.harpMuffles = Self._joined(harpMuffles, other.harpMuffles, kind: .harpPedal, dropped: &dropped, same: ==)
        part.markTable = Self._joined(markTable, other.markTable, kind: .mark, dropped: &dropped, same: Self._sameEntries)

        for (pedal, table) in other.pedals {
            if let mine = pedals[pedal] {
                if !Self._sameEntries(mine, table) {
                    dropped.insert(.pedal)
                }
            } else {
                part.pedals[pedal] = table
            }
        }

        return (part, dropped)
    }

    // MARK: Private Type Methods

    //
    // The table a join keeps of `mine` and `theirs`: `mine`, unless it's empty and `theirs`
    // isn't. When both have entries and they differ, `kind` goes into `dropped`.
    //
    private static func _joined<Table: Collection>(_ mine: Table,
                                                   _ theirs: Table,
                                                   kind: TransformTargets,
                                                   dropped: inout TransformTargets,
                                                   same: (Table, Table) -> Bool) -> Table {
        guard !same(mine, theirs)
        else { return mine }

        if mine.isEmpty {
            return theirs
        }

        if !theirs.isEmpty {
            dropped.insert(kind)
        }

        return mine
    }

    //
    // Whether two tables have the same entries, apart from their entry IDs.
    //
    private static func _sameEntries(_ lhs: DynamicMap<TimeType>,
                                     _ rhs: DynamicMap<TimeType>) -> Bool {
        lhs.map(\.time) == rhs.map(\.time) && lhs.map(\.dynamic) == rhs.map(\.dynamic) && lhs.map(\.extras) == rhs.map(\.extras)
    }

    private static func _sameEntries(_ lhs: HarpPedalTable<TimeType>,
                                     _ rhs: HarpPedalTable<TimeType>) -> Bool {
        lhs.map(\.time) == rhs.map(\.time) && lhs.map(\.pedals) == rhs.map(\.pedals) && lhs.map(\.extras) == rhs.map(\.extras)
    }

    private static func _sameEntries(_ lhs: InstrumentTable<TimeType>,
                                     _ rhs: InstrumentTable<TimeType>) -> Bool {
        lhs.map(\.time) == rhs.map(\.time) && lhs.map(\.instrumentID) == rhs.map(\.instrumentID) && lhs.map(\.extras) == rhs.map(\.extras)
    }

    private static func _sameEntries(_ lhs: PanMap<TimeType>,
                                     _ rhs: PanMap<TimeType>) -> Bool {
        lhs.map(\.time) == rhs.map(\.time) && lhs.map(\.pan) == rhs.map(\.pan) && lhs.map(\.extras) == rhs.map(\.extras)
    }

    private static func _sameEntries(_ lhs: MarkTable<TimeType>,
                                     _ rhs: MarkTable<TimeType>) -> Bool {
        lhs.map(\.time) == rhs.map(\.time) && lhs.map(\.mark) == rhs.map(\.mark) && lhs.map(\.extras) == rhs.map(\.extras)
    }

    private static func _sameEntries(_ lhs: PedalTable<TimeType>,
                                     _ rhs: PedalTable<TimeType>) -> Bool {
        lhs.map(\.time) == rhs.map(\.time) && lhs.map(\.level) == rhs.map(\.level) && lhs.map(\.extras) == rhs.map(\.extras)
    }
}
