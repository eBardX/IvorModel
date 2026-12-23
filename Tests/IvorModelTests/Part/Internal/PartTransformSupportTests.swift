// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct PartTransformSupportTests {
}

// MARK: -

extension PartTransformSupportTests {
    @Test
    func applying_harpMuffleFailure_namesTheTableAndKeepsTheNotes() throws {
        var part = try muffledHarpPart()
        let noteIDs = part.noteIDs
        let plan = part.carryPlan(for: .whole, applyTo: .all, alsoCarry: [])

        #expect(throws: Part<ScoreTime, Pitch>.Error.harpMuffleTableFailure(.invalidAnchor)) {
            try part.applying(plan,
                              notes: { table, _ in table = NoteTable() },
                              harpMuffles: { _, _ throws(HarpMuffleTable<ScoreTime>.Error) in throw .invalidAnchor })
        }
        #expect(!noteIDs.isEmpty)
        #expect(part.noteIDs == noteIDs)
    }

    @Test
    func applying_markFailure_namesTheTableAndKeepsTheNotes() {
        var part = markedPart()
        let noteIDs = part.noteIDs
        let plan = part.carryPlan(for: .whole, applyTo: .all, alsoCarry: [])

        #expect(throws: Part<ScoreTime, Pitch>.Error.markTableFailure(.invalidAnchor)) {
            try part.applying(plan,
                              notes: { table, _ in table = NoteTable() },
                              marks: { _, _ throws(MarkTable<ScoreTime>.Error) in throw .invalidAnchor })
        }
        #expect(!noteIDs.isEmpty)
        #expect(part.noteIDs == noteIDs)
    }

    @Test
    func applying_pedalFailure_namesTheTableAndKeepsTheNotes() {
        var part = StrandFixture.piano(StrandFixture.work())
        let noteIDs = part.noteIDs
        let plan = part.carryPlan(for: .whole, applyTo: .all, alsoCarry: [])

        #expect(throws: Part<ScoreTime, Pitch>.Error.pedalTableFailure(.sustain, .invalidAnchor)) {
            try part.applying(plan,
                              notes: { table, _ in table = NoteTable() },
                              pedals: { _, _ throws(PedalTable<ScoreTime>.Error) in throw .invalidAnchor })
        }
        #expect(!noteIDs.isEmpty)
        #expect(part.noteIDs == noteIDs)
    }

    @Test
    func carryPlan_partsMapUsedByTwoStrands_needsBoth() throws {
        var rightHand = NoteTable<ScoreTime, Pitch>()
        var leftHand = NoteTable<ScoreTime, Pitch>()
        var dynamics = DynamicMap<ScoreTime>()

        rightHand.insert(attack: 0, duration: 1, pitch: .e4)
        leftHand.insert(attack: 0, duration: 1, pitch: .c3)
        dynamics.insert(time: 0, dynamic: .p)

        let part = Part(name: "Piano",
                        strands: [Strand(noteTable: rightHand), Strand(noteTable: leftHand)],
                        dynamicMap: dynamics)
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        var optedIn = work

        try work.move(by: later(1), scope: Work.Scope(strands: [part.strandIDs[0]]))
        try optedIn.move(by: later(1), alsoCarry: .dynamic, scope: Work.Scope(strands: [part.strandIDs[0]]))

        #expect(work.part(part.partID, as: Part<ScoreTime, Pitch>.self)?.dynamicMap.map(\.time) == [0])
        #expect(optedIn.part(part.partID, as: Part<ScoreTime, Pitch>.self)?.dynamicMap.map(\.time) == [1])
    }

    @Test
    func carryPlan_someNotes_carryTheirOwnInstrumentTablesEntriesOnly() throws {
        var notes = NoteTable<ScoreTime, Pitch>()
        var instruments = InstrumentTable<ScoreTime>()

        notes.insert(attack: 0, duration: 1, pitch: .c4)
        notes.insert(attack: 2, duration: 1, pitch: .d4)
        instruments.insert(time: 0, instrumentID: Fixtures.oboe)
        instruments.insert(time: 2, instrumentID: Fixtures.flute)

        let part = Part(name: "Winds", strands: [Strand(noteTable: notes, instrumentTable: instruments)])
        let lastNote = try #require(notes.map(\.noteID).last)
        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        try work.move(by: later(1), scope: Work.Scope(notes: [lastNote]))

        let moved = try scorePart(work, part.partID)

        #expect(moved.strands[0].noteTable.map(\.attack) == [0, 3])
        #expect(moved.strands[0].instrumentTable?.map(\.time) == [0, 3])
    }

    @Test
    func carryPlan_someNotes_carryTheirOwnMapsEntriesOnly() throws {
        var work = ScopeFixture.work()
        let piano = ScopeFixture.piano(work)
        let leftHandNote = try #require(piano.strands[1].noteTable.first?.noteID)
        var optedIn = work

        try work.move(by: later(1), scope: Work.Scope(notes: [leftHandNote]))
        try optedIn.move(by: later(1), alsoCarry: .pedal, scope: Work.Scope(notes: [leftHandNote]))

        let moved = ScopeFixture.piano(work)

        //
        // The left hand's note at 1 takes its own map's entry at 1 along; the pedals stay,
        // unless opted in, when only their entries in the note's range (and the release of a
        // press under way at its end) move.
        //
        #expect(moved.strands[1].noteTable.map(\.attack) == [2].map(scoreTime))
        #expect(moved.strands[1].dynamicMap?.map(\.time) == [2])
        #expect(moved.pedals[.sustain]?.map(\.time) == [0, 2])
        #expect(ScopeFixture.piano(optedIn).pedals[.sustain]?.map(\.time) == [0, 3])
    }

    @Test
    func carryPlan_somePartsWhole_leavesWorkTablesUnlessOptedIn() throws {
        var work = ScopeFixture.work()
        var optedIn = work
        let scope = Work.Scope(parts: [ScopeFixture.pianoID(work)])

        try work.move(by: later(1), scope: scope)
        try optedIn.move(by: later(1), alsoCarry: .tempo, scope: scope)

        #expect(work.tempoMap?.map(\.scoreTime) == [0, 2])
        #expect(ScopeFixture.piano(work).pedals[.sustain]?.map(\.time) == [1, 3])
        #expect(optedIn.tempoMap?.map(\.scoreTime) == [1, 3])
    }

    @Test
    func carryPlan_strandUsingThePartsMap_carriesItButNotPedalsOrPan() throws {
        var work = ScopeFixture.work()
        let (rightHand, _) = ScopeFixture.hands(work)

        try work.move(by: later(1), scope: Work.Scope(strands: [rightHand]))

        let piano = ScopeFixture.piano(work)

        //
        // The right hand is the only strand without its own dynamic map, so the part's is its
        // alone; the pedals and pan are the whole part's.
        //
        #expect(piano.strands[0].noteTable.map(\.attack) == [1, 2].map(scoreTime))
        #expect(piano.strands[1].noteTable.map(\.attack) == [1].map(scoreTime))
        #expect(piano.dynamicMap.map(\.time) == [1])
        #expect(piano.strands[1].dynamicMap?.map(\.time) == [1])
        #expect(piano.pedals[.sustain]?.map(\.time) == [0, 2])
        #expect(piano.panMap.map(\.time) == [0])
    }

    @Test
    func carryPlan_strandWithItsOwnInstrumentTable_carriesOnlyThat() throws {
        var work = StrandFixture.work()
        let (_, leftHand) = StrandFixture.hands(work)

        try work.modifyStrand(leftHand, as: Strand<ScoreTime, Pitch>.self) { strand in
            var table = InstrumentTable<ScoreTime>()

            table.insert(time: 0, instrumentID: Fixtures.oboe)
            strand.instrumentTable = table
        }
        try work.move(by: later(1), scope: Work.Scope(strands: [leftHand]))

        let piano = StrandFixture.piano(work)

        #expect(piano.strands[1].instrumentTable?.map(\.time) == [1])
        #expect(piano.instrumentTable.map(\.time) == [0])
    }

    @Test
    func carryPlan_strandWithItsOwnMap_carriesOnlyThat() throws {
        var work = ScopeFixture.work()
        let (_, leftHand) = ScopeFixture.hands(work)

        try work.move(by: later(1), scope: Work.Scope(strands: [leftHand]))

        let piano = ScopeFixture.piano(work)

        #expect(piano.strands[1].noteTable.map(\.attack) == [2].map(scoreTime))
        #expect(piano.strands[1].dynamicMap?.map(\.time) == [2])
        #expect(piano.dynamicMap.map(\.time) == [0])
    }

    @Test
    func carryPlan_wholeWork_carriesEverything() throws {
        var work = ScopeFixture.work()

        try work.move(by: later(1))

        let piano = ScopeFixture.piano(work)

        #expect(work.tempoMap?.map(\.scoreTime) == [1, 3])
        #expect(piano.dynamicMap.map(\.time) == [1])
        #expect(piano.strands[1].dynamicMap?.map(\.time) == [2])
        #expect(piano.pedals[.sustain]?.map(\.time) == [1, 3])
        #expect(piano.panMap.map(\.time) == [1])
    }

    @Test
    func transformTimeRange_includesHarpPedals() {
        var part = Part<ScoreTime, Pitch>(name: "Harp")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.harpPedals.insert(time: 5, pedals: .allNatural)

        #expect(part.transformTimeRange(part.carryPlan(for: .whole, applyTo: .all, alsoCarry: [])) == 1...5)
        #expect(part.transformTimeRange(part.carryPlan(for: .whole, applyTo: [], alsoCarry: [])) == 1...2)
    }
}
