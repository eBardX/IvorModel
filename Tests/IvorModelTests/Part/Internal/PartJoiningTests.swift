// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct PartJoiningTests {
}

// MARK: -

extension PartJoiningTests {
    @Test
    func extractingStrand_copiesHarpMuffles() throws {
        var part = try muffledHarpPart()

        part.strands.append(Strand())

        let (remaining, extracted) = part.extractingStrand(at: 1)

        #expect(remaining.harpMuffles == part.harpMuffles)
        #expect(extracted.harpMuffles == part.harpMuffles)
    }

    @Test
    func extractingStrand_copiesHarpPedals() {
        var part = HarpPedalFixture.makePart()

        part.strands.append(Strand())

        let (remaining, extracted) = part.extractingStrand(at: 1)

        #expect(remaining.harpPedals == part.harpPedals)
        #expect(extracted.harpPedals == part.harpPedals)
    }

    @Test
    func extractingStrand_copiesThePartsTablesAndAdoptsTheStrandsOwn() {
        let piano = StrandFixture.piano(StrandFixture.work())
        let leftHand = piano.strands[1]
        let (remaining, extracted) = piano.extractingStrand(at: 1)

        #expect(remaining.strandIDs == [piano.strandIDs[0]])
        #expect(extracted.partID != piano.partID)
        #expect(extracted.name == "LH")
        #expect(extracted.strandIDs == [leftHand.strandID])
        #expect(extracted.strands[0].dynamicMap == nil)
        #expect(extracted.dynamicMap.map(\.dynamic) == [.f])
        #expect(extracted.instrumentTable.map(\.instrumentID) == [Fixtures.oboe])
        #expect(extracted.pedals.keys.sorted { $0.rawValue < $1.rawValue } == [.sustain])
        #expect(extracted.noteIDs == leftHand.noteTable.map(\.noteID))
    }

    @Test
    func extractingStrand_renumbersArpeggioGroupsFromOne() throws {
        var notes = NoteTable<ScoreTime, Pitch>()

        try notes.insert(attack: 0, duration: 1, pitch: .c4, ornamentation: .init(arpeggio: .init(group: 7)))

        let part = Part(name: "Piano", strands: [Strand(name: "RH"), Strand(noteTable: notes)])
        let (_, extracted) = part.extractingStrand(at: 1)

        #expect(extracted.strands[0].noteTable.first?.ornamentation?.arpeggio?.group == 1)
    }

    @Test
    func extractingStrand_unnamedStrand_takesThePartsName() {
        let part = Part<ScoreTime, Pitch>(name: "Piano", strands: [Strand(name: "RH"), Strand()])
        let (_, extracted) = part.extractingStrand(at: 1)

        #expect(extracted.name == "Piano")
        #expect(extracted.strands[0].name.isEmpty)
    }

    @Test
    func joining_adoptsHarpPedalsWhenThisPartHasNone() {
        let other = HarpPedalFixture.makePart()
        let (joined, dropped) = Part<ScoreTime, Pitch>(name: "Mine").joining(other)

        #expect(dropped.isEmpty)
        #expect(joined.harpPedals == other.harpPedals)
    }

    @Test
    func joining_adoptsOrDropsMufflesAsHarpPedals() throws {
        let mine = try muffledHarpPart()
        var other = try muffledHarpPart()

        #expect(mine.joining(other).dropped.isEmpty)
        #expect(HarpPedalFixture.makePart().joining(other).part.harpMuffles == other.harpMuffles)

        other.harpMuffles.insert(time: 5, muffle: .all)

        let (joined, dropped) = mine.joining(other)

        #expect(dropped == [.harpPedal])
        #expect(joined.harpMuffles == mine.harpMuffles)
    }

    @Test
    func joining_adoptsWhatThisPartLacks() {
        var other = Part<ScoreTime, Pitch>(name: "Other")
        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)
        other.panMap.insert(time: 0, pan: .left)
        _ = other.markTable.insert(time: 1, mark: .caesura(nil))
        other.pedals[.sustain] = sustain

        let (joined, dropped) = Part<ScoreTime, Pitch>(name: "Mine").joining(other)

        #expect(dropped.isEmpty)
        #expect(joined.panMap.map(\.pan) == [.left])
        #expect(joined.markTable.count == 1)
        #expect(joined.pedals[.sustain]?.count == 1)
    }

    @Test
    func joining_appendsTheOthersStrandsAndKeepsThisPartsName() {
        let mine = Part<ScoreTime, Pitch>(name: "Mine", strands: [Strand(name: "A")])
        let other = Part<ScoreTime, Pitch>(name: "Other", strands: [Strand(name: "B"), Strand(name: "C")])
        let (joined, dropped) = mine.joining(other)

        #expect(joined.partID == mine.partID)
        #expect(joined.name == "Mine")
        #expect(joined.strands.map(\.name) == ["A", "B", "C"])
        #expect(joined.strandIDs == mine.strandIDs + other.strandIDs)
        #expect(dropped.isEmpty)
    }

    @Test
    func joining_differingHarpPedalsAreReportedDropped() {
        let mine = HarpPedalFixture.makePart()
        var other = HarpPedalFixture.makePart()

        other.harpPedals.insert(time: 6, pedals: .allNatural)

        let (joined, dropped) = mine.joining(other)

        #expect(dropped == [.harpPedal])
        #expect(joined.harpPedals == mine.harpPedals)
    }

    @Test
    func joining_differingTablesAreReportedDropped() {
        var mine = Part<ScoreTime, Pitch>(name: "Mine")
        var other = Part<ScoreTime, Pitch>(name: "Other")
        var down = PedalTable<ScoreTime>()
        var up = PedalTable<ScoreTime>()

        down.insert(time: 0, level: .down)
        up.insert(time: 1, level: .down)
        mine.panMap.insert(time: 0, pan: .left)
        other.panMap.insert(time: 0, pan: .center)
        _ = mine.markTable.insert(time: 0, mark: .caesura(nil))
        _ = other.markTable.insert(time: 1, mark: .caesura(nil))
        mine.pedals[.sustain] = down
        other.pedals[.sustain] = up

        let (joined, dropped) = mine.joining(other)

        #expect(dropped == [.mark, .pan, .pedal])
        #expect(joined.panMap.map(\.pan) == [.left])
        #expect(joined.markTable.map(\.time) == [scoreTime(0)])
        #expect(joined.pedals[.sustain]?.map(\.time) == [scoreTime(0)])
    }

    @Test
    func joining_identicalHarpPedalsAreNotReported() {
        let (joined, dropped) = HarpPedalFixture.makePart().joining(HarpPedalFixture.makePart())

        #expect(dropped.isEmpty)
        #expect(joined.harpPedals == HarpPedalFixture.makeTable())
    }

    @Test
    func joining_identicalTablesAreNotReported() {
        var mine = Part<ScoreTime, Pitch>(name: "Mine")
        var other = Part<ScoreTime, Pitch>(name: "Other")

        mine.panMap.insert(time: 0, pan: .left)
        other.panMap.insert(time: 0, pan: .left)
        mine.dynamicMap.insert(time: 0, dynamic: .f)
        other.dynamicMap.insert(time: 0, dynamic: .f)

        let (joined, dropped) = mine.joining(other)

        #expect(dropped.isEmpty)
        #expect(joined.strands[1].dynamicMap == nil)
    }

    @Test
    func joining_keepsHarpPedalsWhenTheOtherHasNone() {
        let mine = HarpPedalFixture.makePart()
        let (joined, dropped) = mine.joining(Part<ScoreTime, Pitch>(name: "Other"))

        #expect(dropped.isEmpty)
        #expect(joined.harpPedals == mine.harpPedals)
    }

    @Test
    func joining_othersDifferingMapsBecomeItsStrandsOwn() {
        var other = Part<ScoreTime, Pitch>(name: "Other", strands: [Strand(name: "B")])

        other.dynamicMap.insert(time: 0, dynamic: .pp)
        other.instrumentTable.insert(time: 0, instrumentID: Fixtures.oboe)

        let (joined, _) = Part<ScoreTime, Pitch>(name: "Mine").joining(other)

        #expect(joined.dynamicMap.isEmpty)
        #expect(joined.strands[1].dynamicMap?.map(\.dynamic) == [.pp])
        #expect(joined.strands[1].instrumentTable?.map(\.instrumentID) == [Fixtures.oboe])
    }

    @Test
    func joining_renumbersTheOthersArpeggioGroupsAboveThisPartsOwn() throws {
        var mineNotes = NoteTable<ScoreTime, Pitch>()
        var otherNotes = NoteTable<ScoreTime, Pitch>()

        try mineNotes.insert(attack: 0, duration: 1, pitch: .c4, ornamentation: .init(arpeggio: .init(group: 1)))
        try otherNotes.insert(attack: 0, duration: 1, pitch: .e4, ornamentation: .init(arpeggio: .init(group: 1)))

        let (joined, _) = Part(name: "Mine", noteTable: mineNotes).joining(Part(name: "Other", noteTable: otherNotes))

        #expect(joined.strands[1].noteTable.first?.ornamentation?.arpeggio?.group == 2)
    }
}
