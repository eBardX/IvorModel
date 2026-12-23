// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct NoteTableSlursTests {
}

// MARK: -

extension NoteTableSlursTests {
    private typealias NoteTableSB = NoteTable<ScoreTime, Pitch>

    @Test
    func partitioned_aNoteLeftWithNoExtras_hasNone() {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4, extras: slurExtras(start: .bare))

        let end = table.insert(attack: 1, duration: 1, pitch: .d4, extras: slurExtras(end: .bare))
        let (_, kept) = table.partitionedSplittingSlurs(by: [end])

        #expect(kept.notes.first?.extras == nil)
        #expect(!kept.hasExtras)
    }

    @Test
    func partitioned_bareSlurs_pairByNesting() {
        var table = NoteTableSB()
        let outerStart = table.insert(attack: 0, duration: 1, pitch: .c4, extras: slurExtras(start: .bare))
        let innerStart = table.insert(attack: 1, duration: 1, pitch: .d4, extras: slurExtras(start: .bare))
        let innerEnd = table.insert(attack: 2, duration: 1, pitch: .e4, extras: slurExtras(end: .bare))
        let outerEnd = table.insert(attack: 3, duration: 1, pitch: .f4, extras: slurExtras(end: .bare))

        let (taken, kept) = table.partitionedSplittingSlurs(by: [outerEnd])

        #expect(slurMarkersByNote(kept) == [outerStart: [], innerStart: ["slurStart"], innerEnd: ["slurEnd"]])
        #expect(slurMarkersByNote(taken) == [outerEnd: []])
    }

    @Test
    func partitioned_endThenStartOnOneNote_splitsOnlyTheBrokenSlur() {
        var table = NoteTableSB()
        let first = table.insert(attack: 0, duration: 1, pitch: .c4, extras: slurExtras(start: .id("1")))
        let pivot = table.insert(attack: 1,
                                 duration: 1,
                                 pitch: .d4,
                                 extras: slurExtras(start: .id("1"), end: .id("1")))
        let last = table.insert(attack: 2, duration: 1, pitch: .e4, extras: slurExtras(end: .id("1")))

        let (taken, kept) = table.partitionedSplittingSlurs(by: [last])

        #expect(slurMarkersByNote(kept) == [first: ["slurStart"], pivot: ["slurEnd"]])
        #expect(slurMarkersByNote(taken) == [last: []])
    }

    @Test
    func partitioned_idsPairWithTheirOwnID() {
        var table = NoteTableSB()
        let startA = table.insert(attack: 0, duration: 1, pitch: .c4, extras: slurExtras(start: .id("a")))
        let startB = table.insert(attack: 1, duration: 1, pitch: .d4, extras: slurExtras(start: .id("b")))
        let endA = table.insert(attack: 2, duration: 1, pitch: .e4, extras: slurExtras(end: .id("a")))
        let endB = table.insert(attack: 3, duration: 1, pitch: .f4, extras: slurExtras(end: .id("b")))

        let (_, kept) = table.partitionedSplittingSlurs(by: [endA])

        #expect(slurMarkersByNote(kept) == [startA: [], startB: ["slurStart"], endB: ["slurEnd"]])
    }

    @Test
    func partitioned_keepsOtherExtrasAndUnpairedHalves() {
        var table = NoteTableSB()
        let dangling = table.insert(attack: 0, duration: 1, pitch: .c4, extras: slurExtras(end: .bare))
        let start = table.insert(attack: 1,
                                 duration: 1,
                                 pitch: .d4,
                                 extras: slurExtras(start: .bare).inserting(Extra.staccato))
        let end = table.insert(attack: 2, duration: 1, pitch: .e4, extras: slurExtras(end: .bare))

        let (_, kept) = table.partitionedSplittingSlurs(by: [end])
        let startNote = kept.notes.first { $0.noteID == start }

        #expect(slurMarkersByNote(kept) == [dangling: ["slurEnd"], start: []])
        #expect(startNote?.extras == Extras(elements: [Extra.staccato]))
    }

    @Test
    func renamingSlurIDs_changesOnlyUsedIDs_toTheLowestFreeNumber() {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4, extras: slurExtras(start: .id("1")))
        table.insert(attack: 1, duration: 1, pitch: .d4, extras: slurExtras(start: .id("3"), end: .id("1")))
        table.insert(attack: 2, duration: 1, pitch: .e4, extras: slurExtras(end: .id("3")))
        table.insert(attack: 3, duration: 1, pitch: .f4, extras: slurExtras(start: .bare))
        table.insert(attack: 4, duration: 1, pitch: .g4, extras: slurExtras(end: .bare))

        let renamed = table.renamingSlurIDs(avoiding: ["1", "2"])

        #expect(table.slurIDs == ["1", "3"])
        #expect(renamed.slurIDs == ["3", "4"])
        #expect(renamed.notes.map(\.noteID) == table.notes.map(\.noteID))
        #expect(renamed.notes.map { slurValues($0) } == [["4"], ["4", "3"], ["3"], [], []])
        #expect(table.renamingSlurIDs(avoiding: ["2"]).notes.map(\.extras) == table.notes.map(\.extras))
    }
}
