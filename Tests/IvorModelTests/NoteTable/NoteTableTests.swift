// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct NoteTableTests {
}

// MARK: -

extension NoteTableTests {
    private typealias NoteTableSB = NoteTable<ScoreTime, Pitch>

    @Test
    func codable() throws {
        var original = NoteTableSB()

        original.insert(attack: 0, duration: 1, pitch: .c4)

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(NoteTableSB.self,
                                               from: data)

        #expect(decoded.pitchRange == original.pitchRange)
        #expect(decoded.timeRange == original.timeRange)
    }

    @Test
    func codable_roundTripKeepsOrnamentationAndFlag() throws {
        var table = ScoreNotes()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        try table.insert(attack: 1, duration: 1, pitch: .c4, ornamentation: trillOrnamentation(written: .d4))

        let decoded = try codingRoundTrip(table)

        #expect(decoded.hasOrnamentation)
        #expect(try decoded.map(\.ornamentation) == [nil, trillOrnamentation(written: .d4)])
    }

    @Test
    func hasExtras_initial() {
        let table = NoteTableSB()

        #expect(!table.hasExtras)
    }

    @Test
    func hasPortamento_initial() {
        let table = NoteTableSB()

        #expect(!table.hasPortamento)
    }

    @Test
    func init_empty() {
        let table = NoteTableSB()

        #expect(table.isEmpty)
        #expect(table.pitchRange == nil)
        #expect(table.timeRange == nil)
    }

    @Test
    func isMonophonic_initial() {
        let table = NoteTableSB()

        #expect(table.isMonophonic)
    }

    @Test
    func pitchRange_initial() {
        let table = NoteTableSB()

        #expect(table.pitchRange == nil)
    }

    @Test
    func timeRange_initial() {
        let table = NoteTableSB()

        #expect(table.timeRange == nil)
    }
}
