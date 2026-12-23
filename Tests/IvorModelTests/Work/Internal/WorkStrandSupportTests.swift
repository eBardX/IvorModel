// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkStrandSupportTests {
}

// MARK: -

extension WorkStrandSupportTests {
    @Test
    func editingContent_invariantBroken_throwsAndLeavesWork() throws {
        var work = StrandFixture.work()
        let original = work.content.body.strandIDs

        #expect(throws: Work.Error.partHasNoStrands(StrandFixture.pianoID(work))) {
            try work.editingContent { content throws(Work.Error) in
                guard case .standardScore(var parts, let tempoMap, let meterTable, let keyTable) = content.cases
                else { return }

                parts[0].strands = []
                content = .standardScore(parts, tempoMap, meterTable, keyTable)
            }
        }
        #expect(work.content.body.strandIDs == original)
    }

    @Test
    func editingContent_lockedWork_throwsWithoutCallingEdit() {
        var work = StrandFixture.work()
        var called = false

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.editingContent { _ throws(Work.Error) in called = true }
        }
        #expect(!called)
    }

    @Test
    func editingContent_success_keepsTheEditAndReturnsItsResult() throws {
        var work = StrandFixture.work()

        let result = try work.editingContent { content throws(Work.Error) -> Int in
            guard case .standardScore(var parts, let tempoMap, let meterTable, let keyTable) = content.cases
            else { return 0 }

            parts.removeLast()
            content = .standardScore(parts, tempoMap, meterTable, keyTable)

            return parts.count
        }

        #expect(result == 1)
        #expect(work.partCount == 1)
    }

    @Test
    func editingContent_throwingEdit_leavesWork() {
        var work = StrandFixture.work()

        #expect(throws: Work.Error.workIsLocked) {
            try work.editingContent { content throws(Work.Error) in
                content = .standardWall([], KeyTable())

                throw .workIsLocked
            }
        }
        #expect(work.partCount == 2)
    }

    @Test
    func noteLocations_findsEveryNote() throws {
        let work = StrandFixture.work()
        let leftHandNote = try #require(StrandFixture.piano(work).strands[1].noteTable.first?.noteID)
        let fluteNote = try #require(StrandFixture.flute(work).strands[0].noteTable.last?.noteID)
        let locations = try Work.noteLocations(of: [leftHandNote, fluteNote], in: work.content.body)

        #expect(locations[leftHandNote]?.part == 0)
        #expect(locations[leftHandNote]?.strand == 1)
        #expect(locations[fluteNote]?.part == 1)
        #expect(locations[fluteNote]?.strand == 0)
    }

    @Test
    func noteLocations_unknownNote_throws() {
        let work = StrandFixture.work()
        let noteID = NoteID()

        #expect(throws: Work.Error.unknownNoteID(noteID)) {
            try Work.noteLocations(of: [noteID], in: work.content.body)
        }
    }

    @Test
    func partIndex_found() throws {
        let work = StrandFixture.work()

        #expect(try Work.partIndex(of: StrandFixture.fluteID(work), in: work.content.body) == 1)
    }

    @Test
    func partIndex_unknownPart_throws() {
        let work = StrandFixture.work()
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            try Work.partIndex(of: partID, in: work.content.body)
        }
    }

    @Test
    func strandLocation_found() throws {
        let work = StrandFixture.work()
        let (_, leftHand) = StrandFixture.hands(work)
        let location = try Work.strandLocation(of: leftHand, in: work.content.body)

        #expect(location.part == 0)
        #expect(location.strand == 1)
    }

    @Test
    func strandLocation_unknownStrand_throws() {
        let work = StrandFixture.work()
        let strandID = StrandID()

        #expect(throws: Work.Error.unknownStrandID(strandID)) {
            try Work.strandLocation(of: strandID, in: work.content.body)
        }
    }
}
