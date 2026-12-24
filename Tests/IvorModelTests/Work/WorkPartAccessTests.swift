// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkPartAccessTests {
}

// MARK: -

extension WorkPartAccessTests {
    @Test
    func keyTable_forAStrand_isTheWorks() throws {
        let keyTable = try makeKeyTable([(0, 2)])
        let work = Work(content: .standardScore([makeTwoHandPiano()], TempoMap(), MeterTable(), keyTable))

        #expect(work.scoreKeyTable(for: allStrandIDs(of: work)[1]) == keyTable)
        #expect(Work(content: .standardWall([], KeyTable())).scoreKeyTable(for: StrandID()) == nil)
    }

    @Test
    func modifyKeyTable_lockedThrows() {
        var work = makeKeyWork(KeyTable())

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyScoreKeyTable { _ in }
        }
    }

    @Test
    func modifyKeyTable_scoreWork() throws {
        var work = makeKeyWork(KeyTable())

        let result = try work.modifyScoreKeyTable { table in
            _ = try? table.insert(time: 0, key: key(3))

            return table.count
        }

        #expect(result == 1)
        #expect(work.scoreKeyTable?.first?.key == key(3))
    }

    @Test
    func modifyKeyTable_wallWorkReturnsNil() throws {
        var work = makeC4WallWork([(0, 1)])
        var called = false

        let result: Void? = try work.modifyScoreKeyTable { _ in called = true }

        #expect(result == nil)
        #expect(!called)
        #expect(work.scoreKeyTable == nil)
    }

    @Test
    func modifyMeterTable_editsTable() throws {
        var work = Work()

        let entryID = try work.modifyMeterTable { table in
            try? table.insert(scoreTime: .zero, meter: meter("5/8"))
        }

        #expect(entryID != nil)
        #expect(work.meterTable?.map(\.meter) == [meter("5/8")])
    }

    @Test
    func modifyMeterTable_lockedWork_throws() {
        var work = Work()

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyMeterTable { _ in }
        }
    }

    @Test
    func modifyMeterTable_wallWork_returnsNilWithoutCallingBody() throws {
        var work = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))
        var called = false

        let result: Void? = try work.modifyMeterTable { _ in called = true }

        #expect(result == nil)
        #expect(!called)
    }

    @Test
    func modifyPart_alreadySharedNoteID_stillEdits() throws {
        var notes = NoteTable<ScoreTime, Pitch>()

        notes.insert(attack: 0, duration: 1, pitch: .c4)

        // `Work.init` doesn't check its content, so the work can start out sharing a note ID.
        let violin = Part<ScoreTime, Pitch>(name: "Violin", noteTable: notes)
        let cello = Part<ScoreTime, Pitch>(name: "Cello", noteTable: notes)
        var work = Work(content: .standardScore([violin, cello], TempoMap(), MeterTable(), KeyTable()))

        try work.modifyPart(cello.partID, as: Part<ScoreTime, Pitch>.self) {
            $0.name = "Viola"
        }

        #expect(work.partName(at: 1) == "Viola")
    }

    @Test
    func modifyPart_editsOnlyMatchingPart() throws {
        let part1 = Part<ScoreTime, Pitch>(name: "Violin")
        let part2 = Part<ScoreTime, Pitch>(name: "Cello")
        var work = Work(content: .standardScore([part1, part2], TempoMap(), MeterTable(), KeyTable()))

        let noteID = try work.modifyPart(part2.partID, as: Part<ScoreTime, Pitch>.self) {
            $0.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        }

        #expect(noteID != nil)
        #expect(work.part(part1.partID, as: Part<ScoreTime, Pitch>.self)?.noteCount == 0)
        #expect(work.part(part2.partID, as: Part<ScoreTime, Pitch>.self)?.strands[0].noteTable.last?.noteID == noteID)
        #expect(work.partIDs == [part1.partID, part2.partID])
    }

    @Test
    func modifyPart_lockedWork_throws() {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        var bodyCalled = false

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyPart(part.partID, as: Part<ScoreTime, Pitch>.self) {
                bodyCalled = true
                $0.name = "Cello"
            }
        }
        #expect(!bodyCalled)
        #expect(work.partName(at: 0) == "Violin")
    }

    @Test
    func modifyPart_missingID_returnsNil() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        var bodyCalled = false

        let result: Void? = try work.modifyPart(PartID(), as: Part<ScoreTime, Pitch>.self) { _ in
            bodyCalled = true
        }

        #expect(result == nil)
        #expect(!bodyCalled)
    }

    @Test
    func modifyPart_sharedNoteID_throwsAndLeavesWork() throws {
        var notes = NoteTable<ScoreTime, Pitch>()

        notes.insert(attack: 0, duration: 1, pitch: .c4)

        let violin = Part<ScoreTime, Pitch>(name: "Violin", noteTable: notes)
        let cello = Part<ScoreTime, Pitch>(name: "Cello")
        var work = Work(content: .standardScore([violin, cello], TempoMap(), MeterTable(), KeyTable()))
        let sharedID = try #require(notes.first?.noteID)

        #expect(throws: Work.Error.duplicateNoteID(sharedID)) {
            try work.modifyPart(cello.partID, as: Part<ScoreTime, Pitch>.self) {
                $0.strands[0].noteTable.merge(with: notes)
                $0.name = "Viola"
            }
        }
        #expect(work.part(cello.partID, as: Part<ScoreTime, Pitch>.self)?.noteCount == 0)
        #expect(work.partName(at: 1) == "Cello")
    }

    @Test
    func modifyPart_wallContent_editsPart() throws {
        let part = Part<WallTime, Frequency>(name: "Violin")
        var work = Work(content: .absoluteWall([part], KeyTable()))

        try work.modifyPart(part.partID, as: Part<WallTime, Frequency>.self) {
            $0.name = "Cello"
        }

        #expect(work.partName(at: 0) == "Cello")
    }

    @Test
    func modifyPart_wrongType_returnsNil() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        var bodyCalled = false

        let result: Void? = try work.modifyPart(part.partID, as: Part<WallTime, Pitch>.self) { _ in
            bodyCalled = true
        }

        #expect(result == nil)
        #expect(!bodyCalled)
        #expect(work.partName(at: 0) == "Violin")
    }

    @Test
    func modifyStrand_editsTheStrandInWhicheverPart() throws {
        var work = Work(content: .standardScore([Part(name: "Flute"), makeTwoHandPiano()], TempoMap(), MeterTable(), KeyTable()))
        let leftHand = allStrandIDs(of: work)[2]

        let noteID = try work.modifyStrand(leftHand, as: Strand<ScoreTime, Pitch>.self) {
            $0.noteTable.insert(attack: 4, duration: 1, pitch: .g3)
        }

        #expect(noteID != nil)
        #expect(work.strand(leftHand, as: Strand<ScoreTime, Pitch>.self)?.noteTable.count == 2)
        #expect(try work.modifyStrand(StrandID(), as: Strand<ScoreTime, Pitch>.self) { _ in } == nil)
        #expect(try work.modifyStrand(leftHand, as: Strand<WallTime, Pitch>.self) { _ in } == nil)
    }

    @Test
    func modifyStrand_lockedWork_throws() {
        var work = Work(content: .standardScore([makeTwoHandPiano()], TempoMap(), MeterTable(), KeyTable()))
        let leftHand = allStrandIDs(of: work)[1]

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyStrand(leftHand, as: Strand<ScoreTime, Pitch>.self) { $0.name = "Left" }
        }
    }

    @Test
    func modifyStrand_sharedNoteID_throwsAndLeavesWork() throws {
        var work = Work(content: .standardScore([makeTwoHandPiano()], TempoMap(), MeterTable(), KeyTable()))
        let strandIDs = allStrandIDs(of: work)
        let rightHand = try #require(work.strand(strandIDs[0], as: Strand<ScoreTime, Pitch>.self))
        let sharedID = try #require(rightHand.noteTable.first?.noteID)

        #expect(throws: Work.Error.duplicateNoteID(sharedID)) {
            try work.modifyStrand(strandIDs[1], as: Strand<ScoreTime, Pitch>.self) {
                $0.noteTable.merge(with: rightHand.noteTable)
            }
        }
        #expect(work.strand(strandIDs[1], as: Strand<ScoreTime, Pitch>.self)?.noteTable.count == 1)
    }

    @Test
    func modifyTempoMap_lockedWork_throws() {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))
        var bodyCalled = false

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyTempoMap { _ in
                bodyCalled = true
            }
        }
        #expect(!bodyCalled)
        #expect(work.tempoMap?.isEmpty == true)
    }

    @Test
    func modifyTempoMap_scoreContent_editsTempoMap() throws {
        var work = Work(content: .keyboardScore([], TempoMap(), MeterTable(), KeyTable()))

        let inserted = try work.modifyTempoMap {
            $0.insert(scoreTime: 1, tempo: .default)
        }

        let entryIDs = work.tempoMap?.map(\.entryID) ?? []

        #expect(inserted?.inserted == true)
        #expect(entryIDs == [inserted?.entryID])
    }

    @Test
    func modifyTempoMap_wallContent_returnsNil() throws {
        var work = Work(content: .standardWall([], KeyTable()))
        var bodyCalled = false

        let result: Void? = try work.modifyTempoMap { _ in
            bodyCalled = true
        }

        #expect(result == nil)
        #expect(!bodyCalled)
    }

    @Test
    func part_found() {
        let part1 = Part<WallTime, NoteNumber>(name: "Violin")
        let part2 = Part<WallTime, NoteNumber>(name: "Cello")
        let work = Work(content: .keyboardWall([part1, part2], KeyTable()))

        #expect(work.part(part2.partID, as: Part<WallTime, NoteNumber>.self)?.name == "Cello")
    }

    @Test
    func part_missingID_returnsNil() {
        let work = Work(content: .keyboardWall([Part(name: "Violin")], KeyTable()))

        #expect(work.part(PartID(), as: Part<WallTime, NoteNumber>.self) == nil)
    }

    @Test
    func part_wrongType_returnsNil() {
        let part = Part<WallTime, NoteNumber>(name: "Violin")
        let work = Work(content: .keyboardWall([part], KeyTable()))

        #expect(work.part(part.partID, as: Part<WallTime, Pitch>.self) == nil)
    }

    @Test
    func strand_missingID_returnsNil() {
        let work = Work(content: .standardScore([makeTwoHandPiano()], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.strand(StrandID(), as: Strand<ScoreTime, Pitch>.self) == nil)
    }

    @Test
    func wallKeyTable_forAStrand_isTheWorks() throws {
        let keyTable = try makeWallKeyTable([(0, 2)])
        let part = Part<WallTime, Pitch>(name: "Violin")
        let work = Work(content: .standardWall([part], keyTable))

        #expect(work.wallKeyTable(for: part.strandIDs[0]) == keyTable)
        #expect(Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable())).wallKeyTable(for: StrandID()) == nil)
    }
}
