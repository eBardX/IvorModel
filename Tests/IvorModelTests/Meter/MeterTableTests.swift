// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiSexp
import XestiTools

struct MeterTableTests {
    private let symbolExtras = Extras(elements: [Extra(name: Extra.meterSymbol.name,
                                                       values: [.string("common")])])
}

// MARK: -

extension MeterTableTests {
    @Test
    func codable_customPulse_withAndWithoutExtras() throws {
        var table = try makePulsedMeterTable("7/8", Fixtures.pulse223)

        try table.insert(scoreTime: 7, meter: meter("7/8"), customPulse: Fixtures.pulse322, extras: makeChannelExtras(1))
        try table.insert(scoreTime: 14, meter: meter("7/8"), extras: makeChannelExtras(1))

        #expect(try JSONDecoder().decode(MeterTable.self, from: JSONEncoder().encode(table)) == table)
        #expect(try SexpDecoder().decode(MeterTable.self, from: SexpEncoder().encode(table)) == table)
    }

    @Test
    func codable_encodesEntriesAndPickup() throws {
        let table = try makeMeterTable([(0, "3/4")], pickup: frac(1, 4))
        let encoder = JSONEncoder()

        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

        let json = try #require(String(data: encoder.encode(table), encoding: .utf8))

        #expect(json == #"{"entries":[["0","3/4"]],"pickup":"1/4"}"#)
    }

    @Test(arguments: [#"{"entries":[["0","3/4"],["0","2/4"]],"pickup":"0"}"#,     // duplicate time
                      #"{"entries":[["1","3/4"],["0","2/4"]],"pickup":"0"}"#,     // out of order
                      #"{"entries":[["1","3/4"]],"pickup":"1/4"}"#,               // no entry at 0
                      #"{"entries":[["0","free"]],"pickup":"1/4"}"#,              // free at 0
                      #"{"entries":[["0","3/4"]],"pickup":"3/4"}"#,               // not shorter than the bar
                      #"{"entries":[["0","3/4"],["1/4","2/4"]],"pickup":"1/2"}"#, // past the second entry
                      #"{"entries":[["0","7/8",null,["1/4","1/4"]]],"pickup":"0"}"#,     // pulse too short
                      #"{"entries":[["0","3/4",null,["3/4","0"]]],"pickup":"0"}"#,       // beat of no length
                      #"{"entries":[["0","free",null,[]]],"pickup":"0"}"#,        // pulse in a free meter
                      #"{"entries":[["0","3/4"]]}"#])                             // pickup missing
    func codable_rejectsInvalidTable(_ json: String) {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(MeterTable.self, from: Data(json.utf8))
        }
    }

    @Test
    func codable_roundTrips() throws {
        var table = try makeMeterTable([(0, "3/4"), (2, "2+2+3/8")], pickup: frac(1, 4))

        try table.insert(scoreTime: 4, meter: meter("4/4"), extras: symbolExtras)

        let data = try JSONEncoder().encode(table)
        let decoded = try JSONDecoder().decode(MeterTable.self, from: data)

        #expect(decoded == table)
        #expect(decoded.hasExtras)
        #expect(decoded.pickup == scoreDuration(frac(1, 4)))
    }

    @Test
    func collection_indexOffsetBy() throws {
        let table = try makeMeterTable([(0, "4/4"), (2, "3/4")])

        #expect(table[table.index(table.startIndex, offsetBy: 1)].scoreTime == 2)
        #expect(table.index(table.startIndex, offsetBy: 2) == table.endIndex)
    }

    @Test
    func equality_comparesThePulse() throws {
        let table = try makePulsedMeterTable("7/8", Fixtures.pulse223)

        #expect(try table == makePulsedMeterTable("7/8", Fixtures.pulse223))
        #expect(try table != makePulsedMeterTable("7/8", Fixtures.pulse322))
        #expect(try table != makePulsedMeterTable("7/8", nil))
        #expect(try Set([table, makePulsedMeterTable("7/8", Fixtures.pulse223), makePulsedMeterTable("7/8", Fixtures.pulse322)]).count == 2)
    }

    @Test
    func equality_ignoresIdentity() throws {
        let table1 = try makeMeterTable([(0, "3/4"), (1, "2/4")], pickup: frac(1, 4))
        let table2 = try makeMeterTable([(0, "3/4"), (1, "2/4")], pickup: frac(1, 4))
        let table3 = try makeMeterTable([(0, "3/4"), (1, "2/4")])

        #expect(table1 == table2)
        #expect(table1.hashValue == table2.hashValue)
        #expect(table1 != table3)
    }

    @Test
    func insert_insidePickup_throws() throws {
        var table = try makeMeterTable([(0, "3/4")], pickup: frac(1, 2))

        #expect(throws: MeterTable.Error.invalidPickup) {
            try table.insert(scoreTime: scoreTime(frac(1, 4)), meter: meter("2/4"))
        }

        // Ending exactly at the pickup is fine.
        try table.insert(scoreTime: scoreTime(frac(1, 2)), meter: meter("2/4"))

        #expect(table.count == 2)
    }

    @Test
    func insert_invalidPulse_throws() throws {
        for (plain, pulse) in [("3/4", Fixtures.pulse223),
                               ("7/8", []),
                               ("7/8", Fixtures.pulse223 + [.zero]),
                               ("free", []),
                               ("free", Fixtures.pulse223)] {
            #expect(throws: MeterTable.Error.invalidPulse(pulse)) {
                _ = try makePulsedMeterTable(plain, pulse)
            }
        }
    }

    @Test
    func insert_keepsEntriesSorted() throws {
        var table = MeterTable()

        try table.insert(scoreTime: 2, meter: meter("3/4"))
        try table.insert(scoreTime: 0, meter: meter("4/4"))
        try table.insert(scoreTime: 1, meter: meter("6/8"))

        #expect(table.map(\.scoreTime) == [0, 1, 2])
        #expect(table.map(\.meter.plain) == ["4/4", "6/8", "3/4"])
    }

    @Test
    func insert_onOccupiedTime_throws() throws {
        var table = try makeMeterTable([(0, "4/4")])

        #expect(throws: MeterTable.Error.entryExists(0)) {
            try table.insert(scoreTime: 0, meter: meter("3/4"))
        }
        #expect(table.count == 1)
    }

    @Test
    func insert_pulseOfTheMeter_isNone() throws {
        let table = try makePulsedMeterTable("6/8", meter("6/8").pulse)

        #expect(table.first?.customPulse == nil)
        #expect(table.first?.pulse == meter("6/8").pulse)
    }

    @Test
    func insert_tracksExtras() throws {
        var table = MeterTable()

        try table.insert(scoreTime: 0, meter: meter("4/4"))

        #expect(!table.hasExtras)

        try table.insert(scoreTime: 1, meter: meter("4/4"), extras: symbolExtras)

        #expect(table.hasExtras)
        #expect(table.last?.extras == symbolExtras)
    }

    @Test
    func move_entryAtZero_resetsPickup() throws {
        var table = try makeMeterTable([(0, "4/4"), (2, "3/4")], pickup: frac(1, 2))
        let entry = try #require(table.first)

        let result = try table.move(entryID: entry.entryID, to: 1)

        #expect(result)
        #expect(table.pickup == .zero)
    }

    @Test
    func move_intoPickup_throws() throws {
        var table = try makeMeterTable([(0, "4/4"), (1, "3/4")], pickup: frac(1, 2))
        let entry = try #require(table.last)

        #expect(throws: MeterTable.Error.invalidPickup) {
            try table.move(entryID: entry.entryID, to: scoreTime(frac(1, 4)))
        }
        #expect(table.last?.scoreTime == 1)
    }

    @Test
    func move_keepsThePulse() throws {
        var table = try makePulsedMeterTable("7/8", Fixtures.pulse223)
        let entryID = try #require(table.first?.entryID)

        try table.move(entryID: entryID, to: 1)

        #expect(table.pulse(at: 1) == Fixtures.pulse223)
        #expect(table.pulse(at: 0).isEmpty)
    }

    @Test
    func move_ontoOccupiedTime_throws() throws {
        var table = try makeMeterTable([(0, "4/4"), (1, "3/4")])
        let entry = try #require(table.last)

        #expect(throws: MeterTable.Error.entryExists(0)) {
            try table.move(entryID: entry.entryID, to: 0)
        }
    }

    @Test
    func move_reordersAndKeepsIdentity() throws {
        var table = try makeMeterTable([(0, "4/4"), (1, "3/4"), (2, "2/4")])
        let entry = try #require(table.last)

        let result = try table.move(entryID: entry.entryID, to: scoreTime(frac(1, 2)))

        #expect(result)
        #expect(table.map(\.scoreTime) == [0, scoreTime(frac(1, 2)), 1])
        #expect(table.map(\.meter.plain) == ["4/4", "2/4", "3/4"])
        #expect(table[table.index(after: table.startIndex)].entryID == entry.entryID)
    }

    @Test
    func move_toItsOwnTime_changesNothing() throws {
        var table = MeterTable()
        let entryID = try table.insert(scoreTime: 0, meter: #require(Meter(plain: "4/4")))
        let original = table
        let wasMoved = try table.move(entryID: entryID, to: 0)

        #expect(wasMoved)
        #expect(table == original)
    }

    @Test
    func move_unknownEntry_returnsFalse() throws {
        var table = try makeMeterTable([(0, "3/4")])

        let result = try table.move(entryID: EntryID(), to: 1)

        #expect(!result)
    }

    @Test
    func remove_entryAtZero_resetsPickup() throws {
        var table = try makeMeterTable([(0, "3/4"), (1, "2/4")], pickup: frac(1, 4))
        let first = try #require(table.first)

        let result = table.remove(entryID: first.entryID)

        #expect(result)
        #expect(table.pickup == .zero)
        #expect(table.map(\.scoreTime) == [1])
    }

    @Test
    func remove_unknownEntry_returnsFalse() throws {
        var table = try makeMeterTable([(0, "3/4")])

        let result = table.remove(entryID: EntryID())

        #expect(!result)
        #expect(table.count == 1)
    }

    @Test
    func setPickup_pastSecondEntry_throws() throws {
        var table = try makeMeterTable([(0, "3/4"), (frac(1, 4), "2/4")])

        try table.setPickup(scoreDuration(frac(1, 4)))

        #expect(throws: MeterTable.Error.invalidPickup) {
            try table.setPickup(scoreDuration(frac(1, 2)))
        }
    }

    @Test
    func setPickup_validatesInvariants() throws {
        var table = try makeMeterTable([(0, "3/4"), (1, "2/4")])

        try table.setPickup(scoreDuration(frac(1, 4)))

        #expect(table.pickup == scoreDuration(frac(1, 4)))

        // Not shorter than the bar.
        #expect(throws: MeterTable.Error.invalidPickup) {
            try table.setPickup(scoreDuration(frac(3, 4)))
        }

        // Back to none.
        try table.setPickup(.zero)

        #expect(table.pickup == .zero)
    }

    @Test
    func setPickup_withoutMeteredEntryAtZero_throws() throws {
        var late = try makeMeterTable([(1, "3/4")])
        var free = try makeMeterTable([(0, "free")])
        var empty = MeterTable()

        #expect(throws: MeterTable.Error.invalidPickup) { try late.setPickup(scoreDuration(frac(1, 4))) }
        #expect(throws: MeterTable.Error.invalidPickup) { try free.setPickup(scoreDuration(frac(1, 4))) }
        #expect(throws: MeterTable.Error.invalidPickup) { try empty.setPickup(scoreDuration(frac(1, 4))) }
    }

    @Test
    func update_entryAtZeroThatCantHoldPickup_throws() throws {
        var table = try makeMeterTable([(0, "3/4")], pickup: frac(1, 2))
        let entry = try #require(table.first)

        #expect(throws: MeterTable.Error.invalidPickup) {
            try table.update(entryID: entry.entryID, meter: meter("2/4"))
        }
        #expect(throws: MeterTable.Error.invalidPickup) {
            try table.update(entryID: entry.entryID, meter: .free)
        }
        #expect(table.first?.meter == meter("3/4"))

        let result = try table.update(entryID: entry.entryID, meter: meter("4/4"))

        #expect(result)
    }

    @Test
    func update_keepsIdentityAndTime() throws {
        var table = try makeMeterTable([(0, "3/4"), (1, "2/4")])
        let entry = try #require(table.last)

        let result = try table.update(entryID: entry.entryID, meter: meter("5/8"), extras: symbolExtras)

        #expect(result)

        let updated = try #require(table.last)

        #expect(updated.entryID == entry.entryID)
        #expect(updated.scoreTime == 1)
        #expect(updated.meter == meter("5/8"))
        #expect(table.hasExtras)
    }

    @Test
    func update_setsAndClearsThePulse() throws {
        var table = try makePulsedMeterTable("7/8", Fixtures.pulse223)
        let entryID = try #require(table.first?.entryID)

        try table.update(entryID: entryID, meter: meter("7/8"), customPulse: Fixtures.pulse322)

        #expect(table.first?.customPulse == Fixtures.pulse322)

        #expect(throws: MeterTable.Error.invalidPulse(Fixtures.pulse322)) {
            try table.update(entryID: entryID, meter: meter("3/4"), customPulse: Fixtures.pulse322)
        }

        #expect(table.first?.customPulse == Fixtures.pulse322)

        try table.update(entryID: entryID, meter: meter("7/8"))

        #expect(table.first?.customPulse == nil)
    }

    @Test
    func update_unknownEntry_returnsFalse() throws {
        var table = try makeMeterTable([(0, "3/4")])

        let result = try table.update(entryID: EntryID(), meter: meter("4/4"))

        #expect(!result)
    }
}
