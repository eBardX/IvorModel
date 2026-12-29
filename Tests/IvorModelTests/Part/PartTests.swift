// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct PartTests {
}

// MARK: -

extension PartTests {
    private typealias PartSB = Part<ScoreTime, Pitch>

    @Test
    func aggregates_spanEveryStrand() {
        let part = makeTwoHandPiano()

        #expect(part.noteCount == 3)
        #expect(part.pitchRange == Pitch.c3...Pitch.g4)
        #expect(part.timeRange == scoreTime(0)...scoreTime(3))
        #expect(part.attackingIn(scoreTime(1)...scoreTime(1)).count == 2)
        #expect(part.soundingIn(scoreTime(0)...scoreTime(0)).count == 1)
        #expect(part.pitchIn(Pitch.c3...Pitch.c3).count == 1)
    }

    @Test
    func attackingIn_matching() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        let matchID = part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .c4)

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .e4)

        let result = part.attackingIn(0...2)

        #expect(result == [matchID])
    }

    @Test
    func attackingIn_notMatching() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 5, duration: 1, pitch: .c4)

        let result = part.attackingIn(0...2)

        #expect(result.isEmpty)
    }

    @Test
    func codable() throws {
        let original = Part<ScoreTime, Pitch>(name: "Violin")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data)

        #expect(decoded.name == original.name)
        #expect(decoded.timeRange == nil)
        #expect(decoded.dynamicMap.isEmpty)
        #expect(decoded.instrumentTable.isEmpty)
        #expect(decoded.panMap.isEmpty)
    }

    @Test
    func codable_extrasRoundTrip() throws {
        let part = Part<ScoreTime, Pitch>(name: "Violin", extras: makeChannelExtras(3))
        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: JSONEncoder().encode(part))

        #expect(decoded.extras == part.extras)
    }

    @Test
    func codable_harpMufflesRoundTrip() throws {
        let original = try muffledHarpPart()
        let data = try JSONEncoder().encode(original)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["harpMuffles"] != nil)

        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data)

        #expect(decoded.harpMuffles == original.harpMuffles)
    }

    @Test
    func codable_harpPedalsRoundTrip() throws {
        let original = HarpPedalFixture.makePart()
        let data = try JSONEncoder().encode(original)
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["harpPedals"] != nil)

        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data)

        #expect(decoded.harpPedals == original.harpPedals)
    }

    @Test
    func codable_keepsPartID() throws {
        let original = Part<ScoreTime, Pitch>(name: "Violin")
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data)

        #expect(decoded.partID == original.partID)
    }

    @Test
    func codable_missingPedalsKeyThrows() throws {
        let data = try JSONEncoder().encode(Part<ScoreTime, Pitch>(name: "Violin"))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["pedals"] = nil

        let stripped = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: stripped)
        }
    }

    @Test
    func codable_noExtrasOmitsKey() throws {
        let data = try JSONEncoder().encode(Part<ScoreTime, Pitch>(name: "Violin"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["extras"] == nil)
        #expect(try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data).extras == nil)
    }

    @Test
    func codable_noPedalsEncodesEmptyObject() throws {
        let data = try JSONEncoder().encode(Part<ScoreTime, Pitch>(name: "Violin"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let pedals = try #require(object["pedals"] as? [String: Any])

        #expect(pedals.isEmpty)
    }

    @Test
    func codable_normalizesName() throws {
        let data = try JSONEncoder().encode(Part<ScoreTime, Pitch>(name: "Violin"))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["name"] = " Violin \n 1 "

        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self,
                                               from: JSONSerialization.data(withJSONObject: object))

        #expect(decoded.name == "Violin 1")
    }

    @Test
    func codable_omitsEmptyHarpMuffles() throws {
        let data = try JSONEncoder().encode(HarpPedalFixture.makePart())
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["harpMuffles"] == nil)

        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data)

        #expect(decoded.harpMuffles.isEmpty)
    }

    @Test
    func codable_omitsEmptyHarpPedals() throws {
        let data = try JSONEncoder().encode(Part<ScoreTime, Pitch>(name: "Empty"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["harpPedals"] == nil)

        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data)

        #expect(decoded.harpPedals.isEmpty)
    }

    @Test
    func codable_omitsEmptyMarksAndNilRules() throws {
        let data = try JSONEncoder().encode(PartSB(name: "Empty"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["markTable"] == nil)
        #expect(object["interpretationRules"] == nil)

        let decoded = try JSONDecoder().decode(PartSB.self, from: data)

        #expect(decoded.markTable.isEmpty)
        #expect(decoded.interpretationRules == nil)
    }

    @Test
    func codable_pedalsRoundTrip() throws {
        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 1, level: .down)
        sustain.insert(time: 3, level: .up)
        sustain.insert(time: 3, level: .down)

        let part = Part<ScoreTime, Pitch>(name: "Piano", pedals: [.sustain: sustain])
        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: JSONEncoder().encode(part))

        #expect(Array(decoded.pedals.keys) == [.sustain])
        #expect(decoded.pedals[.sustain]?.map(\.time) == [1, 3, 3])
        #expect(decoded.pedals[.sustain]?.map(\.level) == [.down, .up, .down])
    }

    @Test
    func codable_playersEncodedOnlyWhenNotOne() throws {
        var part = Part<ScoreTime, Pitch>(name: "P")
        let plain = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(part)) as? [String: Any])

        #expect(part.players == .one)
        #expect(plain["players"] == nil)

        part.players = .section

        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: JSONEncoder().encode(part))

        #expect(decoded.players == .section)
    }

    @Test
    func codable_rejectsDuplicateStrandIDs() throws {
        let strand = Strand<ScoreTime, Pitch>()
        let part = Part<ScoreTime, Pitch>(partID: PartID(), name: "Bad", strands: [strand, strand])

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: JSONEncoder().encode(part))
        }
    }

    @Test
    func codable_rejectsNoStrands() throws {
        let part = Part<ScoreTime, Pitch>(partID: PartID(), name: "Bad", strands: [])

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: JSONEncoder().encode(part))
        }
    }

    @Test
    func codable_roundTrip() throws {
        var original = markedPart()

        original.interpretationRules = markedPartRules()

        let decoded = try codingRoundTrip(original)

        #expect(decoded.markTable.map(\.time) == original.markTable.map(\.time))
        #expect(decoded.markTable.map(\.mark) == original.markTable.map(\.mark))
        #expect(decoded.interpretationRules == markedPartRules())
    }

    @Test
    func codable_roundTripsStrands() throws {
        let part = makeTwoHandPiano()
        let decoded = try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: JSONEncoder().encode(part))

        #expect(decoded.strandIDs == part.strandIDs)
        #expect(decoded.strands.map(\.name) == ["RH", "LH"])
        #expect(decoded.strands.map(\.noteTable.count) == [2, 1])
        #expect(decoded.strands[1].dynamicMap?.map(\.dynamic) == [.p])
    }

    @Test
    func codable_targetGradeEncodedOnlyWhenSet() throws {
        var part = Part<ScoreTime, Pitch>(name: "P")
        let plain = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(part)) as? [String: Any])

        #expect(plain["targetGrade"] == nil)

        part.targetGrade = .amateur

        let data = try JSONEncoder().encode(part)
        let set = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(set["targetGrade"] as? String == "amateur")
        #expect(try JSONDecoder().decode(Part<ScoreTime, Pitch>.self, from: data).targetGrade == .amateur)
    }

    @Test
    func duplicated() {
        let original = Part<ScoreTime, Pitch>(name: "Piano")
        let duplicate = original.duplicated()

        #expect(duplicate.partID != original.partID)
        #expect(duplicate.name == original.name)
        #expect(duplicate.dynamicMap.isEmpty == original.dynamicMap.isEmpty)
        #expect(duplicate.instrumentTable.isEmpty == original.instrumentTable.isEmpty)
        #expect(duplicate.panMap.isEmpty == original.panMap.isEmpty)
    }

    @Test
    func duplicated_givesNewStrandIDs() {
        let part = makeTwoHandPiano()
        let copy = part.duplicated()

        #expect(Set(copy.strandIDs).isDisjoint(with: part.strandIDs))
        #expect(copy.strands.map(\.name) == ["RH", "LH"])
        #expect(Set(copy.noteIDs).isDisjoint(with: part.noteIDs))
    }

    @Test
    func duplicated_givesNotesFreshIDs() throws {
        var noteTable = NoteTable<ScoreTime, Pitch>()

        noteTable.insert(attack: 0, duration: 1, pitch: .c4, extras: sampleExtras("first"))
        noteTable.insert(attack: 1, duration: 1, startPitch: .d4, endPitch: .e4)
        try noteTable.insert(attack: 2, duration: 1, pitch: .g4, ornamentation: fullOrnamentation())

        let original = Part<ScoreTime, Pitch>(name: "Piano", noteTable: noteTable)
        let copy = original.duplicated()

        #expect(Set(copy.strands[0].noteTable.map(\.noteID)).isDisjoint(with: original.strands[0].noteTable.map(\.noteID)))
        #expect(copy.strands[0].noteTable.count == original.strands[0].noteTable.count)

        for (copied, kept) in zip(copy.strands[0].noteTable, original.strands[0].noteTable) {
            #expect(copied.attack == kept.attack)
            #expect(copied.duration == kept.duration)
            #expect(copied.startPitch == kept.startPitch)
            #expect(copied.endPitch == kept.endPitch)
            #expect(copied.extras == kept.extras)
            #expect(copied.ornamentation == kept.ornamentation)
        }
    }

    @Test
    func duplicated_keepsExtras() {
        let part = Part<ScoreTime, Pitch>(name: "Violin", extras: makeChannelExtras(3))

        #expect(part.duplicated().extras == part.extras)
    }

    @Test
    func duplicated_keepsHarpMuffles() throws {
        let original = try muffledHarpPart()

        #expect(original.duplicated().harpMuffles == original.harpMuffles)
    }

    @Test
    func duplicated_keepsHarpPedals() {
        let original = HarpPedalFixture.makePart()
        let copy = original.duplicated()

        #expect(copy.partID != original.partID)
        #expect(copy.harpPedals == original.harpPedals)
    }

    @Test
    func duplicated_keepsMarksAndRules() {
        var original = markedPart()

        original.interpretationRules = markedPartRules()

        let copy = original.duplicated()

        #expect(copy.partID != original.partID)
        #expect(copy.markTable.map(\.mark) == original.markTable.map(\.mark))
        #expect(copy.interpretationRules == markedPartRules())
    }

    @Test
    func duplicated_keepsPedals() {
        var soft = PedalTable<ScoreTime>()

        soft.insert(time: 2, level: .down)

        let part = Part<ScoreTime, Pitch>(name: "Piano", pedals: [.soft: soft])

        #expect(part.duplicated().pedals[.soft]?.map(\.time) == [2])
    }

    @Test
    func extras_emptyAssignmentBecomesNil() {
        var part = Part<ScoreTime, Pitch>(name: "Violin", extras: makeChannelExtras(3))

        part.extras = Extras()

        #expect(part.extras == nil)
    }

    @Test
    func init_defaults() {
        let part = Part<ScoreTime, Pitch>(name: "Piano")

        #expect(part.name == "Piano")
        #expect(part.timeRange == nil)
        #expect(part.dynamicMap.isEmpty)
        #expect(part.instrumentTable.isEmpty)
        #expect(part.panMap.isEmpty)
        #expect(part.pedals.isEmpty)
    }

    @Test
    func init_dropsEmptyPedalTables() {
        var sustain = PedalTable<ScoreTime>()

        sustain.insert(time: 0, level: .down)

        let part = Part<ScoreTime, Pitch>(name: "Piano",
                                          pedals: [.sostenuto: PedalTable(), .sustain: sustain])

        #expect(Array(part.pedals.keys) == [.sustain])
    }

    @Test
    func init_emptyExtrasBecomeNil() {
        #expect(Part<ScoreTime, Pitch>(name: "Violin", extras: Extras()).extras == nil)
    }

    @Test
    func init_extras() {
        #expect(Part<ScoreTime, Pitch>(name: "Violin", extras: makeChannelExtras(3)).extras == makeChannelExtras(3))
    }

    @Test
    func init_generatesUniquePartID() {
        let part1 = Part<ScoreTime, Pitch>(name: "Piano")
        let part2 = Part<ScoreTime, Pitch>(name: "Piano")

        #expect(part1.partID != part2.partID)
    }

    @Test
    func init_name() {
        let part = Part<ScoreTime, Pitch>(name: "Cello")

        #expect(part.name == "Cello")
    }

    @Test
    func init_normalizesName() {
        #expect(Part<ScoreTime, Pitch>(name: "  Violin\t 1 ").name == "Violin 1")
        #expect(Part<ScoreTime, Pitch>(name: "   ").name.isEmpty)
    }

    @Test
    func init_noteTable_makesOneUnnamedStrand() {
        let part = Part<ScoreTime, Pitch>(name: "Flute")

        #expect(part.strands.count == 1)
        #expect(part.strands[0].name.isEmpty)
    }

    @Test
    func init_targetGradeDefaultsToNil() {
        #expect(Part<ScoreTime, Pitch>(name: "P").targetGrade == nil)
    }

    @Test
    func interpretationRules_emptyIsStoredAsNil() {
        var part = PartSB(name: "Test", interpretationRules: InterpretationRules())

        #expect(part.interpretationRules == nil)

        part.interpretationRules = InterpretationRules(grace: GraceRules())

        #expect(part.interpretationRules == nil)
    }

    @Test
    func mergedNoteTable_holdsEveryNoteInTimeOrder() {
        let merged = makeTwoHandPiano().mergedNoteTable

        #expect(merged.map(\.attack) == [0, 1, 1].map(scoreTime))
        #expect(merged.count == 3)
    }

    @Test
    func modifyStrand_editsOnlyThatStrand() {
        var part = makeTwoHandPiano()
        let leftHand = part.strandIDs[1]

        let result: Void? = part.modifyStrand(leftHand) { $0.name = "Left" }

        #expect(result != nil)
        #expect(part.strands.map(\.name) == ["RH", "Left"])
        #expect(part.modifyStrand(StrandID()) { $0.name = "None" } == nil)
    }

    @Test
    func name_assignmentNormalizes() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.name = " Viola \n da  gamba "

        #expect(part.name == "Viola da gamba")
    }

    @Test
    func pedals_assignmentDropsEmptyTables() {
        var part = Part<ScoreTime, Pitch>(name: "Piano")

        part.pedals[.legato] = PedalTable()

        #expect(part.pedals.isEmpty)

        part.pedals[.legato, default: PedalTable()].insert(time: 1, level: .down)

        #expect(part.pedals[.legato]?.count == 1)

        if let entryID = part.pedals[.legato]?.first?.entryID {
            part.pedals[.legato]?.remove(entryID: entryID)
        }

        #expect(part.pedals.isEmpty)
    }

    @Test
    func pitchIn_matching() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        let matchID = part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .e4)

        part.strands[0].noteTable.insert(attack: 1, duration: 1, pitch: .a4)

        let result = part.pitchIn(.c4...(.g4))

        #expect(result == [matchID])
    }

    @Test
    func pitchIn_notMatching() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .a4)

        let result = part.pitchIn(.c4...(.g4))

        #expect(result.isEmpty)
    }

    @Test
    func resolution_usesOwnTablesOrThePart() {
        let part = makeTwoHandPiano()

        #expect(part.dynamicMap(for: part.strands[0]).isEmpty)
        #expect(part.dynamicMap(for: part.strands[1]).map(\.dynamic) == [.p])
        #expect(part.instrumentTable(for: part.strands[1]).isEmpty)
    }

    @Test
    func soundingIn_matching() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        // Attacks before the range, but sustains through it.
        let overlapID = part.strands[0].noteTable.insert(attack: 0, duration: 10, pitch: .c4)

        let result = part.soundingIn(5...6)

        #expect(result == [overlapID])
    }

    @Test
    func soundingIn_notMatching() {
        var part = Part<ScoreTime, Pitch>(name: "Violin")

        part.strands[0].noteTable.insert(attack: 10, duration: 1, pitch: .c4)

        let result = part.soundingIn(0...2)

        #expect(result.isEmpty)
    }

    @Test
    func strandLookup_findsByID() {
        let part = makeTwoHandPiano()

        #expect(part.strand(part.strandIDs[1])?.name == "LH")
        #expect(part.index(ofStrandID: part.strandIDs[1]) == 1)
        #expect(part.strand(StrandID()) == nil)
    }

    @Test
    func timeRange_empty() {
        let part = Part<ScoreTime, Pitch>(name: "Flute")

        #expect(part.timeRange == nil)
    }

    @Test
    func unusedArpeggioGroup_looksAcrossStrands() throws {
        var rightHand = NoteTable<ScoreTime, Pitch>()
        var leftHand = NoteTable<ScoreTime, Pitch>()

        try rightHand.insert(attack: 0, duration: 1, pitch: .c4, ornamentation: .init(arpeggio: .init(group: 2)))
        try leftHand.insert(attack: 0, duration: 1, pitch: .c3, ornamentation: .init(arpeggio: .init(group: 5)))

        let part = Part(name: "Piano", strands: [Strand(noteTable: rightHand), Strand(noteTable: leftHand)])

        #expect(part.unusedArpeggioGroup == 6)
        #expect(Part<ScoreTime, Pitch>(name: "Empty").unusedArpeggioGroup == 1)
    }
}
