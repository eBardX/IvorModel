// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct MarkTableInternalTests {
}

// MARK: -

extension MarkTableInternalTests {
    private typealias StoredEntry = MarkTable<ScoreTime>.StoredEntry

    @Test
    func convertedTimes_dropsAMarkWhoseSpanConvertsToZero() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: quarterFermataMark(1))
        table.insert(time: 2, mark: .caesura(nil))

        let converted = table.convertedTimes { _ in scoreTime(5) }

        #expect(converted.map(\.mark) == [.caesura(nil)])
        #expect(converted.map(\.time) == [5])
    }

    @Test
    func convertedTimes_keepsTheOrderAtOneTime() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: .caesura(nil))
        table.insert(time: 1, mark: quarterFermataMark(1))

        let converted = table.convertedTimes { $0 }

        #expect(converted.map(\.mark) == [.caesura(nil), quarterFermataMark(1)])
    }

    @Test
    func convertedTimes_mapsTimesAndSpans() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: quarterFermataMark(1))
        table.insert(time: 2, mark: .caesura(nil))

        let converted = table.convertedTimes { scoreTime($0.numberValue * 2) }

        #expect(converted.map(\.time) == [2, 4])
        #expect(converted.map(\.mark) == [quarterFermataMark(2), .caesura(nil)])
    }

    @Test
    func convertedTimes_spanConvertsAtTheMark() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: quarterFermataMark(4))

        //
        // Squaring times: a whole note starting at 1 ends at 2, so it spans 4 − 1 = 3.
        //
        let converted = table.convertedTimes { scoreTime($0.numberValue * $0.numberValue) }

        #expect(converted.map(\.mark) == [.fermata(Fermata(), span: positiveDur(3))])
    }

    @Test
    func deduplicated_empty() {
        #expect(MarkTable<ScoreTime>.deduplicated([]).isEmpty)
    }

    @Test
    func deduplicated_foldsOnlyNeighbors() {
        let first = StoredEntry(time: 1, mark: .caesura(nil), extras: nil)
        let duplicate = StoredEntry(time: 1, mark: .caesura(nil), extras: nil)
        let fermata = StoredEntry(time: 1, mark: quarterFermataMark(1), extras: nil)
        let again = StoredEntry(time: 1, mark: .caesura(nil), extras: nil)
        let result = MarkTable<ScoreTime>.deduplicated([first, duplicate, fermata, again])

        #expect(result.map(\.entryID) == [first.entryID, fermata.entryID, again.entryID])
    }

    @Test
    func firstIndex_entryID_found() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: .caesura(nil))

        let (entryID, _) = table.insert(time: 2, mark: quarterFermataMark(1))

        #expect(table.firstIndex(entryID: entryID) == 1)
    }

    @Test
    func firstIndex_entryID_notFound() {
        let position = MarkTable<ScoreTime>().firstIndex(entryID: EntryID())

        #expect(position == nil)
    }

    @Test
    func insertionIndex_afterEntriesAtTheSameTime() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: .caesura(nil))
        table.insert(time: 1, mark: quarterFermataMark(1))
        table.insert(time: 3, mark: .caesura(nil))

        #expect(table.insertionIndex(for: 1) == 2)
    }

    @Test
    func insertionIndex_empty() {
        #expect(MarkTable<ScoreTime>().insertionIndex(for: 1) == 0)
    }

    @Test
    func insertionIndex_middle() {
        var table = MarkTable<ScoreTime>()

        table.insert(time: 1, mark: .caesura(nil))
        table.insert(time: 3, mark: .caesura(nil))

        #expect(table.insertionIndex(for: 2) == 1)
    }

    @Test
    func trimmed_keepsOnlyWhatLiesWithin() {
        var table = MarkTable<ScoreTime>()

        for time: ScoreTime in [0, 1, 2, 3, 4] {
            table.insert(time: time, mark: .caesura(nil))
        }

        #expect(table.trimmed(to: 1...3).map(\.time) == [1, 2, 3])
        #expect(MarkTable<ScoreTime>().trimmed(to: 1...3).isEmpty)
    }
}
