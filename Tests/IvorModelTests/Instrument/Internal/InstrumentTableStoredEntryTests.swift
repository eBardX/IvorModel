// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct InstrumentTableStoredEntryTests {
    private let guitar: InstrumentID

    init() throws {
        self.guitar = instrumentID("Guitar")
    }
}

// MARK: -

extension InstrumentTableStoredEntryTests {
    private typealias StoredEntry = InstrumentTable<ScoreTime>.StoredEntry

    @Test
    func codable_extended() throws {
        let original = StoredEntry(time: 1,
                                   instrumentID: guitar,
                                   extras: Extras(elements: [Extra(name: "muted")]))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StoredEntry.self,
                                               from: data)

        #expect(decoded.time == original.time)
        #expect(decoded.instrumentID == original.instrumentID)
        #expect(decoded.extras == original.extras)
    }

    @Test
    func codable_nilInstrumentID() throws {
        let original = StoredEntry(time: 1,
                                   instrumentID: nil,
                                   extras: Extras(elements: [Extra(name: "muted")]))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StoredEntry.self,
                                               from: data)

        #expect(String(data: data, encoding: .utf8)?.contains("null") == true)
        #expect(decoded.instrumentID == nil)
        #expect(decoded == original)
    }

    @Test
    func codable_nilInstrumentID_withoutExtras() throws {
        let original = StoredEntry(time: 1,
                                   instrumentID: nil,
                                   extras: nil)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StoredEntry.self,
                                               from: data)

        #expect(decoded == original)
        #expect(decoded.instrumentID == nil)
    }

    @Test
    func codable_simple() throws {
        let original = StoredEntry(time: 1,
                                   instrumentID: guitar,
                                   extras: nil)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StoredEntry.self,
                                               from: data)

        #expect(decoded.time == original.time)
        #expect(decoded.instrumentID == original.instrumentID)
        #expect(decoded.extras == nil)
    }

    @Test
    func comparable() {
        let earlier = StoredEntry(time: 1, instrumentID: guitar, extras: nil)
        let later = StoredEntry(time: 2, instrumentID: nil, extras: nil)

        #expect(earlier < later)
        #expect(!(later < earlier))
    }

    @Test
    func entryID_defaultsToFreshIdentity() {
        let e1 = StoredEntry(time: 1, instrumentID: guitar, extras: nil)
        let e2 = StoredEntry(time: 1, instrumentID: guitar, extras: nil)

        #expect(e1.entryID != e2.entryID)
    }

    @Test
    func entryID_explicit() {
        let entryID = EntryID()
        let entry = StoredEntry(entryID: entryID, time: 1, instrumentID: guitar, extras: nil)

        #expect(entry.entryID == entryID)
    }

    @Test
    func equality_ignoresIdentity() {
        let e1 = StoredEntry(time: 1, instrumentID: guitar, extras: nil)
        let e2 = StoredEntry(time: 1, instrumentID: guitar, extras: nil)

        #expect(e1.entryID != e2.entryID)
        #expect(e1 == e2)
    }

    @Test
    func extras_extended() {
        let extras = Extras(elements: [Extra(name: "muted")])
        let entry = StoredEntry(time: 1, instrumentID: guitar, extras: extras)

        #expect(entry.extras == extras)
    }

    @Test
    func extras_simple() {
        let entry = StoredEntry(time: 1, instrumentID: guitar, extras: nil)

        #expect(entry.extras == nil)
    }

    @Test
    func init_extended() {
        let entry = StoredEntry(time: 1,
                                instrumentID: guitar,
                                extras: Extras(elements: [Extra(name: "muted")]))

        #expect(entry.extras != nil)
    }

    @Test
    func init_simple() {
        let entry = StoredEntry(time: 1, instrumentID: guitar, extras: nil)

        #expect(entry.extras == nil)
    }

    @Test
    func init_simple_emptyExtras() {
        let entry = StoredEntry(time: 1, instrumentID: guitar, extras: Extras())

        #expect(entry.extras == nil)
    }

    @Test
    func instrument() {
        let entry = StoredEntry(time: 1, instrumentID: guitar, extras: nil)

        #expect(entry.instrumentID == guitar)
    }

    @Test
    func time() {
        let entry = StoredEntry(time: 3, instrumentID: guitar, extras: nil)

        #expect(entry.time == 3)
    }
}
