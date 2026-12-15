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
    func carryPlan_partsMapUsedByTwoStrands_needsBoth() throws {
        var rightHand = NoteTable<BeatTime, Pitch>()
        var leftHand = NoteTable<BeatTime, Pitch>()
        var dynamics = DynamicMap<BeatTime>()

        rightHand.insert(attack: 0, duration: 1, pitch: .e4)
        leftHand.insert(attack: 0, duration: 1, pitch: .c3)
        dynamics.insert(time: 0, dynamic: .p)

        let part = Part(name: "Piano",
                        strands: [Strand(noteTable: rightHand), Strand(noteTable: leftHand)],
                        dynamicMap: dynamics)
        var work = Work(content: .standardBeat([part], TempoMap(), MeterTable(), KeyTable()))
        var optedIn = work

        try work.move(by: later(1), scope: Work.Scope(strands: [part.strandIDs[0]]))
        try optedIn.move(by: later(1), alsoCarry: .dynamic, scope: Work.Scope(strands: [part.strandIDs[0]]))

        #expect(work.part(part.partID, as: Part<BeatTime, Pitch>.self)?.dynamicMap.map(\.time) == [0])
        #expect(optedIn.part(part.partID, as: Part<BeatTime, Pitch>.self)?.dynamicMap.map(\.time) == [1])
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
        #expect(moved.strands[1].noteTable.map(\.attack) == [2].map(beatTime))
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

        #expect(work.tempoMap?.map(\.beatTime) == [0, 2])
        #expect(ScopeFixture.piano(work).pedals[.sustain]?.map(\.time) == [1, 3])
        #expect(optedIn.tempoMap?.map(\.beatTime) == [1, 3])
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
        #expect(piano.strands[0].noteTable.map(\.attack) == [1, 2].map(beatTime))
        #expect(piano.strands[1].noteTable.map(\.attack) == [1].map(beatTime))
        #expect(piano.dynamicMap.map(\.time) == [1])
        #expect(piano.strands[1].dynamicMap?.map(\.time) == [1])
        #expect(piano.pedals[.sustain]?.map(\.time) == [0, 2])
        #expect(piano.panMap.map(\.time) == [0])
    }

    @Test
    func carryPlan_strandWithItsOwnInstrumentTable_carriesOnlyThat() throws {
        var work = StrandFixture.work()
        let (_, leftHand) = StrandFixture.hands(work)

        try work.modifyStrand(leftHand, as: Strand<BeatTime, Pitch>.self) { strand in
            var table = InstrumentTable<BeatTime>()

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

        #expect(piano.strands[1].noteTable.map(\.attack) == [2].map(beatTime))
        #expect(piano.strands[1].dynamicMap?.map(\.time) == [2])
        #expect(piano.dynamicMap.map(\.time) == [0])
    }

    @Test
    func carryPlan_wholeWork_carriesEverything() throws {
        var work = ScopeFixture.work()

        try work.move(by: later(1))

        let piano = ScopeFixture.piano(work)

        #expect(work.tempoMap?.map(\.beatTime) == [1, 3])
        #expect(piano.dynamicMap.map(\.time) == [1])
        #expect(piano.strands[1].dynamicMap?.map(\.time) == [2])
        #expect(piano.pedals[.sustain]?.map(\.time) == [1, 3])
        #expect(piano.panMap.map(\.time) == [1])
    }

    @Test
    func transformTimeRange_includesHarpPedals() {
        var part = Part<BeatTime, Pitch>(name: "Harp")

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)
        part.harpPedals.insert(time: 5, pedals: .allNatural)

        #expect(part.transformTimeRange(part.carryPlan(for: .whole, applyTo: .all, alsoCarry: [])) == 1...5)
        #expect(part.transformTimeRange(part.carryPlan(for: .whole, applyTo: [], alsoCarry: [])) == 1...2)
    }
}
