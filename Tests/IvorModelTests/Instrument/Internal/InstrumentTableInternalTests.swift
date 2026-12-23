// © 2025–2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct InstrumentTableInternalTests {
    private let guitar: InstrumentID
    private let piano: InstrumentID

    init() throws {
        self.guitar = instrumentID("Guitar")
        self.piano = instrumentID("Piano")
    }
}

// MARK: -

extension InstrumentTableInternalTests {
    @Test
    func deduplicated_empty() {
        #expect(InstrumentTable<ScoreTime>.deduplicated([]).isEmpty)
    }

    @Test
    func deduplicated_keepsFirstOccurrence() {
        let first = InstrumentTable<ScoreTime>.StoredEntry(time: 1, instrumentID: guitar, extras: nil)
        let duplicate = InstrumentTable<ScoreTime>.StoredEntry(time: 1, instrumentID: guitar, extras: nil)
        let distinct = InstrumentTable<ScoreTime>.StoredEntry(time: 2, instrumentID: piano, extras: nil)
        let result = InstrumentTable<ScoreTime>.deduplicated([first, duplicate, distinct])

        #expect(result.count == 2)
        #expect(result[0].entryID == first.entryID)
        #expect(result[1].entryID == distinct.entryID)
    }

    @Test
    func fillingGaps_movesEveryEntryAtTheFirstTimeToZero() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 2, instrumentID: guitar)
        table.insert(time: 2, instrumentID: nil)
        table.insert(time: 3, instrumentID: guitar)

        let filled = table.fillingGaps(with: piano)

        #expect(filled.map(\.time) == [0, 0, 3])
        #expect(filled.map(\.instrumentID) == [guitar, piano, guitar])
        #expect(InstrumentTable<ScoreTime>().fillingGaps(with: piano).isEmpty)
    }

    @Test
    func firstIndex_entryID_found() throws {
        var table = InstrumentTable<ScoreTime>()
        var foundEntryID: EntryID?

        table.insert(time: 1, instrumentID: guitar)

        for entry in table {
            foundEntryID = entry.entryID
        }

        #expect(try table.firstIndex(entryID: #require(foundEntryID)) == 0)
    }

    @Test
    func firstIndex_entryID_notFound() {
        let table = InstrumentTable<ScoreTime>()
        let position = table.firstIndex(entryID: EntryID())

        #expect(position == nil)
    }

    @Test
    func firstIndex_found() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 2, instrumentID: piano)

        #expect(table.firstIndex(time: 2, instrumentID: piano, extras: nil) == 1)
    }

    @Test
    func firstIndex_notFound() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1, instrumentID: guitar)

        let index = table.firstIndex(time: 2, instrumentID: piano, extras: nil)

        #expect(index == nil)
    }

    @Test
    func hasExtras_withExtras() {
        let entries = [InstrumentTable<ScoreTime>.StoredEntry(time: 1,
                                                              instrumentID: guitar,
                                                              extras: Extras(elements: [Extra(name: "muted")]))]

        #expect(InstrumentTable<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func hasExtras_withoutExtras() {
        let entries = [InstrumentTable<ScoreTime>.StoredEntry(time: 1, instrumentID: guitar, extras: nil)]

        #expect(!InstrumentTable<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func insertionIndex_empty() {
        let table = InstrumentTable<ScoreTime>()

        #expect(table.insertionIndex(for: 1) == 0)
    }

    @Test
    func insertionIndex_middle() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 3, instrumentID: piano)

        #expect(table.insertionIndex(for: 2) == 1)
    }

    @Test
    func instrumentIDsResolvingGaps_empty() {
        let vanilla = instrumentID("Vanilla")

        #expect(InstrumentTable<ScoreTime>().instrumentIDs(resolvingGapsTo: vanilla) == [vanilla])
    }

    @Test
    func instrumentIDsResolvingGaps_leadingGapAndNilEntry() {
        let vanilla = instrumentID("Vanilla")
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 2, instrumentID: nil)
        table.insert(time: 3, instrumentID: piano)

        #expect(table.instrumentIDs(resolvingGapsTo: vanilla) == [vanilla, guitar, piano])
    }

    @Test
    func instrumentIDsResolvingGaps_noGap() {
        let vanilla = instrumentID("Vanilla")
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: guitar)
        table.insert(time: 3, instrumentID: piano)
        table.insert(time: 5, instrumentID: guitar)

        #expect(table.instrumentIDs(resolvingGapsTo: vanilla) == [guitar, piano])
    }

    @Test
    func mappingInstrumentIDs_canSwapTwo() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: guitar)
        table.insert(time: 1, instrumentID: nil)
        table.insert(time: 2, instrumentID: piano)

        let mapped = table.mappingInstrumentIDs([guitar: piano, piano: guitar])

        #expect(mapped.map(\.instrumentID) == [piano, nil, guitar])
        #expect(mapped.map(\.entryID) == table.map(\.entryID))
    }

    @Test
    func replacingInstrumentID_collapsesExactDuplicates() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 1, instrumentID: guitar)
        table.insert(time: 1, instrumentID: piano)
        table.insert(time: 2, instrumentID: guitar)

        let replaced = table.replacingInstrumentID(piano, with: guitar)

        #expect(replaced.map(\.time) == [1, 2])
        #expect(replaced.map(\.instrumentID) == [guitar, guitar])
    }

    @Test
    func replacingInstrumentID_keepsIdentitiesAndExtras() {
        var table = InstrumentTable<ScoreTime>()
        let extras = Extras(elements: [Extra(name: "muted")])

        let entryID = table.insert(time: 1, instrumentID: piano, extras: extras).entryID

        table.insert(time: 2, instrumentID: guitar)

        let replaced = table.replacingInstrumentID(piano, with: nil)

        #expect(replaced.first?.entryID == entryID)
        #expect(replaced.first?.instrumentID == nil)
        #expect(replaced.first?.extras == extras)
        #expect(replaced.last?.instrumentID == guitar)
        #expect(replaced.hasExtras)
    }

    @Test
    func trimmed_entersTheInstrumentInForceAtTheStart() {
        let extras = Extras(elements: [Extra(name: "tag")])
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: piano, extras: extras)
        table.insert(time: 2, instrumentID: guitar)
        table.insert(time: 4, instrumentID: piano)

        let trimmed = table.trimmed(to: 1...3)

        #expect(trimmed.map(\.time) == [1, 2])
        #expect(trimmed.map(\.instrumentID) == [piano, guitar])
        #expect(trimmed.first?.extras == extras)
    }

    @Test
    func trimmed_gapAtTheStart_isEntered() {
        var table = InstrumentTable<ScoreTime>()

        #expect(table.trimmed(to: 1...3).map(\.time) == [1])
        #expect(table.trimmed(to: 1...3).map(\.instrumentID) == [nil])

        table.insert(time: 2, instrumentID: guitar)

        #expect(table.trimmed(to: 1...3).map(\.time) == [1, 2])
        #expect(table.trimmed(to: 1...3).map(\.instrumentID) == [nil, guitar])
    }

    @Test
    func trimmed_keepsEntriesAtTheEdges() {
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: guitar)
        table.insert(time: 1, instrumentID: piano)
        table.insert(time: 3, instrumentID: guitar)

        #expect(table.trimmed(to: 1...3).map(\.time) == [1, 3])
        #expect(table.trimmed(to: 1...3).map(\.instrumentID) == [piano, guitar])
    }
}
