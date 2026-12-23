// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkExtractNoteEventsTests {
}

// MARK: -

extension WorkExtractNoteEventsTests {
    @Test
    func extractNoteEvents_absoluteScore_returnsMatchingOverloadOnly() {
        var part = Part<ScoreTime, Frequency>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let work = Work(content: .absoluteScore([part], TempoMap(), MeterTable(), KeyTable()))

        let matching: [Work.TaggedNoteEvent<ScoreTime, Frequency>]? = work.extractNoteEvents()
        let mismatch1: [Work.TaggedNoteEvent<WallTime, Frequency>]? = work.extractNoteEvents()
        let mismatch2: [Work.TaggedNoteEvent<ScoreTime, NoteNumber>]? = work.extractNoteEvents()
        let mismatch3: [Work.TaggedNoteEvent<WallTime, NoteNumber>]? = work.extractNoteEvents()
        let mismatch4: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()
        let mismatch5: [Work.TaggedNoteEvent<WallTime, Pitch>]? = work.extractNoteEvents()

        #expect(matching != nil)
        #expect(mismatch1 == nil)
        #expect(mismatch2 == nil)
        #expect(mismatch3 == nil)
        #expect(mismatch4 == nil)
        #expect(mismatch5 == nil)
    }

    @Test
    func extractNoteEvents_absoluteWall_returnsMatchingOverloadOnly() {
        var part = Part<WallTime, Frequency>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: Frequency(440))

        let work = Work(content: .absoluteWall([part], KeyTable()))

        let matching: [Work.TaggedNoteEvent<WallTime, Frequency>]? = work.extractNoteEvents()
        let mismatch: [Work.TaggedNoteEvent<ScoreTime, Frequency>]? = work.extractNoteEvents()

        #expect(matching != nil)
        #expect(mismatch == nil)
    }

    @Test
    func extractNoteEvents_emptyWork_returnsEmptyArrayNotNil() throws {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        let events: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()
        let unwrapped = try #require(events)

        #expect(unwrapped.isEmpty)
    }

    @Test
    func extractNoteEvents_ignoresOrnamentation() throws {
        var plain = ScoreNotes()
        var ornamented = ScoreNotes()

        plain.insert(attack: 0, duration: 1, pitch: .c4)
        try ornamented.insert(attack: 0,
                              duration: 1,
                              pitch: .c4,
                              ornamentation: .init(graceBefore: graceFigure([.d4]), ornament: ornament(.trill, .step(.above, written: nil))))

        #expect(plain.extractNoteEvents() == ornamented.extractNoteEvents())
    }

    @Test
    func extractNoteEvents_keyboardScore_returnsMatchingOverloadOnly() {
        var part = Part<ScoreTime, NoteNumber>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: NoteNumber(60))

        let work = Work(content: .keyboardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let matching: [Work.TaggedNoteEvent<ScoreTime, NoteNumber>]? = work.extractNoteEvents()
        let mismatch: [Work.TaggedNoteEvent<WallTime, NoteNumber>]? = work.extractNoteEvents()

        #expect(matching != nil)
        #expect(mismatch == nil)
    }

    @Test
    func extractNoteEvents_keyboardWall_returnsMatchingOverloadOnly() {
        var part = Part<WallTime, NoteNumber>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: NoteNumber(60))

        let work = Work(content: .keyboardWall([part], KeyTable()))

        let matching: [Work.TaggedNoteEvent<WallTime, NoteNumber>]? = work.extractNoteEvents()
        let mismatch: [Work.TaggedNoteEvent<ScoreTime, NoteNumber>]? = work.extractNoteEvents()

        #expect(matching != nil)
        #expect(mismatch == nil)
    }

    @Test
    func extractNoteEvents_multiPart_mergesSortedByAttackTimeAcrossParts() throws {
        var part1 = Part<ScoreTime, Pitch>(name: "Violin")
        var part2 = Part<ScoreTime, Pitch>(name: "Cello")

        // Each part's own notes are contiguous (no gaps), so `extractNoteEvents()` doesn't insert
        // any rest events for that part; only the cross-part merge/sort is under test here.
        part1.strands[0].noteTable.insert(attack: 0, duration: 2, pitch: .c4)
        part1.strands[0].noteTable.insert(attack: 2, duration: 2, pitch: .d4)

        part2.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .e3)
        part2.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .f3)
        part2.strands[0].noteTable.insert(attack: 2, duration: 2, pitch: .g3)

        let part1ID = part1.partID
        let part2ID = part2.partID
        let work = Work(content: .standardScore([part1, part2], TempoMap(), MeterTable(), KeyTable()))

        let events: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()
        let unwrapped = try #require(events)

        #expect(unwrapped.map(\.attack) == [0, 0, 1, 2, 2])
        #expect(unwrapped.map(\.partID) == [part1ID, part2ID, part2ID, part1ID, part2ID])
    }

    @Test
    func extractNoteEvents_partWithEmptyNoteTable_returnsEmptyArrayNotNil() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let events: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()
        let unwrapped = try #require(events)

        #expect(unwrapped.isEmpty)
    }

    @Test
    func extractNoteEvents_singlePart_matchesNoteTableExtractionAndAttackTimes() throws {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 2, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 3, pitch: .d4)
        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .e4)

        let expectedEvents = part.strands[0].noteTable.extractNoteEvents()
        let partID = part.partID
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let events: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()
        let unwrapped = try #require(events)

        #expect(unwrapped.count == expectedEvents.count)
        #expect(unwrapped.map(\.noteEvent) == expectedEvents)
        #expect(unwrapped.allSatisfy { $0.partID == partID })

        #expect(unwrapped[0].attack == 0)
        #expect(unwrapped[1].attack == 2)
        #expect(unwrapped[2].attack == 5)

        #expect(unwrapped[0].attack == part.strands[0].noteTable.timeRange?.lowerBound)
    }

    @Test
    func extractNoteEvents_standardScore_returnsMatchingOverloadOnly() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let matching: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()
        let mismatch: [Work.TaggedNoteEvent<WallTime, Pitch>]? = work.extractNoteEvents()

        #expect(matching != nil)
        #expect(mismatch == nil)
    }

    @Test
    func extractNoteEvents_standardWall_returnsMatchingOverloadOnly() {
        var part = Part<WallTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        let work = Work(content: .standardWall([part], KeyTable()))

        let matching: [Work.TaggedNoteEvent<WallTime, Pitch>]? = work.extractNoteEvents()
        let mismatch: [Work.TaggedNoteEvent<ScoreTime, Pitch>]? = work.extractNoteEvents()

        #expect(matching != nil)
        #expect(mismatch == nil)
    }
}
