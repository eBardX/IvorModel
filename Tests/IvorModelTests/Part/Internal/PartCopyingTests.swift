// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct PartCopyingTests {
}

// MARK: -

extension PartCopyingTests {
    @Test
    func changingInstrumentTables_changesThePartsAndEachStrandsOwn() {
        var part = StrandFixture.piano(StrandFixture.work())
        var ownTable = InstrumentTable<ScoreTime>()

        ownTable.insert(time: 0, instrumentID: Fixtures.oboe)
        part.strands[1].instrumentTable = ownTable

        let changed = part.changingInstrumentTables { $0.mappingInstrumentIDs([Fixtures.oboe: Fixtures.flute]) }

        #expect(changed.instrumentTable.map(\.instrumentID) == [Fixtures.flute])
        #expect(changed.strands[0].instrumentTable == nil)
        #expect(changed.strands[1].instrumentTable?.map(\.instrumentID) == [Fixtures.flute])
        #expect(changed.noteIDs == part.noteIDs)
    }

    @Test
    func renewingIDs_mapsEachOldNoteIDToItsNewOne() {
        let piano = StrandFixture.piano(StrandFixture.work())
        let (renewed, noteIDs) = piano.renewingIDs()

        #expect(renewed.partID != piano.partID)
        #expect(Set(renewed.strandIDs).isDisjoint(with: piano.strandIDs))
        #expect(Set(renewed.noteIDs).isDisjoint(with: piano.noteIDs))
        #expect(piano.noteIDs.map { noteIDs[$0] } == renewed.noteIDs)
        #expect(renewed.strands.map { $0.noteTable.map(\.startPitch) } == piano.strands.map { $0.noteTable.map(\.startPitch) })
    }

    @Test
    func takingNotes_bothEndsOfASlur_keepsIt() throws {
        let strand = violinStrands(slurredViolinWork())[0]
        let part = Part(name: "Violin", strands: [strand])
        let taken = try #require(part.takingNotes(Set(strand.noteTable.map(\.noteID))))

        #expect(slurMarkers(in: taken.strands[0]) == [[Extra.slurStart.name], [], [Extra.slurEnd.name]])
    }

    @Test
    func takingNotes_keepsOnlyThoseNotesAndTheirStrands() throws {
        let piano = StrandFixture.piano(StrandFixture.work())
        let noteID = try #require(piano.strands[0].noteTable.map(\.noteID).last)
        let taken = try #require(piano.takingNotes([noteID]))

        #expect(taken.partID == piano.partID)
        #expect(taken.strandIDs == [piano.strandIDs[0]])
        #expect(taken.noteIDs == [noteID])
    }

    @Test
    func takingNotes_noneOfThePartsNotes_isNil() {
        let piano = StrandFixture.piano(StrandFixture.work())

        #expect(piano.takingNotes([]) == nil)
        #expect(piano.takingNotes([NoteID()]) == nil)
    }

    @Test
    func takingNotes_oneEndOfASlur_dropsIt() throws {
        let strand = violinStrands(slurredViolinWork())[0]
        let part = Part(name: "Violin", strands: [strand])
        let noteID = try #require(strand.noteTable.first?.noteID)
        let taken = try #require(part.takingNotes([noteID]))

        #expect(slurMarkers(in: taken.strands[0]) == [[]])
    }

    @Test
    func takingNotes_trimsTheTablesToTheNotes() throws {
        let piano = StrandFixture.piano(StrandFixture.work())
        let noteID = try #require(piano.strands[0].noteTable.map(\.noteID).last)
        let taken = try #require(piano.takingNotes([noteID]))

        //
        // The G4 sounds from 1 to 2, so what's in force at 1 starts each table.
        //
        #expect(taken.dynamicMap.map(\.time) == [1])
        #expect(taken.dynamicMap.map(\.dynamic) == [.p])
        #expect(taken.instrumentTable.map(\.time) == [1])
        #expect(taken.instrumentTable.map(\.instrumentID) == [Fixtures.oboe])
        #expect(taken.pedals[.sustain]?.map(\.time) == [1, 2])
        #expect(taken.pedals[.sustain]?.map(\.level) == [.down, .up])
    }
}
