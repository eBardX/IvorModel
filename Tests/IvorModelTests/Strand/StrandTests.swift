// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct StrandTests {
}

// MARK: -

extension StrandTests {
    @Test
    func codable_leavesOutTablesItDoesNotHave() throws {
        let strand = Strand<ScoreTime, Pitch>(name: "RH")
        let object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(strand)) as? [String: Any])

        #expect(object["instrumentTable"] == nil)
        #expect(object["dynamicMap"] == nil)
        #expect(object["extras"] == nil)
    }

    @Test
    func codable_roundTripsEverything() throws {
        var notes = NoteTable<ScoreTime, Pitch>()
        var dynamics = DynamicMap<ScoreTime>()
        var instruments = InstrumentTable<ScoreTime>()

        notes.insert(attack: 0, duration: 1, pitch: .c4)
        dynamics.insert(time: 0, dynamic: .f)
        instruments.insert(time: 0, instrumentID: Fixtures.oboe)

        let strand = Strand(name: "Great",
                            noteTable: notes,
                            instrumentTable: instruments,
                            dynamicMap: dynamics,
                            balance: -3,
                            extras: sampleExtras("strand"))
        let decoded = try JSONDecoder().decode(Strand<ScoreTime, Pitch>.self, from: JSONEncoder().encode(strand))

        #expect(decoded.strandID == strand.strandID)
        #expect(decoded.name == "Great")
        #expect(decoded.noteTable.count == 1)
        #expect(decoded.instrumentTable?.map(\.instrumentID) == [Fixtures.oboe])
        #expect(decoded.dynamicMap?.map(\.dynamic) == [.f])
        #expect(decoded.balance == -3)
        #expect(decoded.extras == sampleExtras("strand"))
    }

    @Test
    func codable_writesBalanceAlways() throws {
        let strand = Strand<ScoreTime, Pitch>(name: "RH")
        let object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(strand)) as? [String: Any])

        #expect(object["balance"] as? Int == 0)
    }

    @Test
    func duplicated_givesNewIdentities() {
        var notes = NoteTable<ScoreTime, Pitch>()

        notes.insert(attack: 0, duration: 1, pitch: .c4)

        let strand = Strand(name: "LH", noteTable: notes, dynamicMap: DynamicMap())
        let copy = strand.duplicated()

        #expect(copy.strandID != strand.strandID)
        #expect(copy.name == "LH")
        #expect(copy.dynamicMap != nil)
        #expect(Set(copy.noteTable.map(\.noteID)).isDisjoint(with: strand.noteTable.map(\.noteID)))
    }

    @Test
    func duplicated_keepsBalance() {
        let strand = Strand<ScoreTime, Pitch>(name: "RH", balance: 4)

        #expect(strand.duplicated().balance == 4)
    }

    @Test
    func init_clampsBalance() {
        var strand = Strand<ScoreTime, Pitch>(balance: 99)

        #expect(strand.balance == 12)

        strand.balance = -99

        #expect(strand.balance == -12)

        strand.balance = 5

        #expect(strand.balance == 5)
    }

    @Test
    func init_defaults() {
        let strand = Strand<WallTime, NoteNumber>()

        #expect(strand.name.isEmpty)
        #expect(strand.noteTable.isEmpty)
        #expect(strand.instrumentTable == nil)
        #expect(strand.dynamicMap == nil)
        #expect(strand.balance == 0)
        #expect(strand.extras == nil)
    }

    @Test
    func init_normalizesNameAndExtras() {
        var strand = Strand<ScoreTime, Pitch>(name: "  Right\nHand ", extras: Extras(elements: []))

        #expect(strand.name == "Right Hand")
        #expect(strand.extras == nil)

        strand.name = " Pedals "
        strand.extras = Extras(elements: [])

        #expect(strand.name == "Pedals")
        #expect(strand.extras == nil)
    }
}
