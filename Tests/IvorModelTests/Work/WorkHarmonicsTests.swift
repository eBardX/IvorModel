// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkHarmonicsTests {
}

// MARK: -

extension WorkHarmonicsTests {
    @Test
    func harpNoteIDs_areThoseOfTheHarpPart() throws {
        let work = try Work(content: .standardScore([harpPart([quarterNote(0, .c4), quarterNote(1, .e4)], entries: [(0, "")]),
                                                     renderingPart([quarterNote(0, .g4)])],
                                                    TempoMap(),
                                                    MeterTable(),
                                                    KeyTable()))

        #expect(try work.harpNoteIDs(partID: work.partIDs[0]) == Set(firstStrandNotes(of: work).map(\.noteID)))
        #expect(work.harpNoteIDs(partID: work.partIDs[1]).isEmpty)
        #expect(work.harpNoteIDs(partID: PartID()).isEmpty)
    }

    @Test
    func markAndUnmark_keepOtherExtras_andCountChanges() throws {
        var work = try renderingWork([renderingPart([WrittenNote(0, frac(1, 4), .c4, extras: Extras(elements: [.accent])),
                                                     quarterNote(1, .e4)])])
        let ids = try Set(firstStrandNotes(of: work).map(\.noteID))

        #expect(try work.markHarmonics(ids) == 2)
        #expect(try work.markHarmonics(ids) == 0)
        #expect(try firstStrandNotes(of: work).map(\.extras) == [Extras(elements: [.accent, .harmonic]), Extras(elements: [.harmonic])])
        #expect(try work.unmarkHarmonics(ids) == 2)
        #expect(try work.unmarkHarmonics(ids) == 0)
        #expect(try firstStrandNotes(of: work).map(\.extras) == [Extras(elements: [.accent]), nil])
    }

    @Test
    func markAndUnmark_refuseALockedWork_andAnUnknownNote() throws {
        var work = try renderingWork([renderingPart([quarterNote(0, .c4)])])
        let unknown = NoteID()

        #expect(throws: Work.Error.unknownNoteID(unknown)) { try work.markHarmonics([unknown]) }
        #expect(throws: Work.Error.unknownNoteID(unknown)) { try work.unmarkHarmonics([unknown]) }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) { try work.markHarmonics([]) }
        #expect(throws: Work.Error.workIsLocked) { try work.unmarkHarmonics([]) }
    }
}
