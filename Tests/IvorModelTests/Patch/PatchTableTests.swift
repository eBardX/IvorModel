// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import Testing
import XestiTools

struct PatchTableTests {
}

// MARK: -

extension PatchTableTests {
    @Test
    func codable_encodesInInstrumentIDOrder() throws {
        var table = PatchTable()

        table[instrumentID: instrumentID("Zither")] = try makeAssignment(program: 2)
        table[instrumentID: instrumentID("Alto")] = try makeAssignment(program: 1)

        let json = try #require(String(data: JSONEncoder().encode(table), encoding: .utf8))
        let alto = try #require(json.range(of: instrumentID("Alto").stringValue))
        let zither = try #require(json.range(of: instrumentID("Zither").stringValue))

        #expect(alto.lowerBound < zither.lowerBound)
    }

    @Test
    func codable_rejectsDuplicateInstrumentID() {
        let entry = #"["\#(Fixtures.vanilla.stringValue)",{"patch":{"generalMIDI1":{"program":1}}}]"#

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(PatchTable.self, from: Data("[\(entry),\(entry)]".utf8))
        }
    }

    @Test
    func codable_roundTrip() throws {
        let original = try PatchTable([Fixtures.vanilla: makeAssignment(program: 1),
                                       instrumentID("Chocolate"): makeAssignment(program: 20, channel: 4)])
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(PatchTable.self, from: data)

        #expect(decoded == original)
    }

    @Test
    func init_empty() {
        let table = PatchTable()

        #expect(table.instrumentIDs.isEmpty)
        #expect(table.isEmpty)
    }

    @Test
    func instrumentIDs_sorted() throws {
        let table = try PatchTable([instrumentID("Zither"): makeAssignment(program: 2),
                                    instrumentID("Alto"): makeAssignment(program: 1)])

        #expect(table.instrumentIDs == [instrumentID("Alto"), instrumentID("Zither")])
    }

    @Test
    func subscript_setsAndRemoves() throws {
        var table = PatchTable()
        let organ = try makeAssignment(program: 20)

        table[instrumentID: Fixtures.vanilla] = organ

        #expect(table[instrumentID: Fixtures.vanilla] == organ)
        #expect(table.count == 1)

        table[instrumentID: Fixtures.vanilla] = nil

        #expect(table[instrumentID: Fixtures.vanilla] == nil)
        #expect(table.isEmpty)
    }
}
