// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct HarpMuffleTableStoredEntryTests {
}

// MARK: -

extension HarpMuffleTableStoredEntryTests {
    private typealias StoredEntrySB = HarpMuffleTable<ScoreTime>.StoredEntry

    @Test
    func codable_decodingGivesAFreshIdentity() throws {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: nil)
        let decoded = try codingRoundTrip(entry)

        #expect(decoded == entry)
        #expect(decoded.entryID != entry.entryID)
    }

    @Test
    func codable_encodesTimeAndMuffleText() throws {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: nil)

        #expect(try encodedJSON(entry) == #"["2","bass"]"#)
    }

    @Test
    func codable_encodesTrailingExtras() throws {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: sampleExtras("x"))

        #expect(try encodedJSON(entry).hasPrefix(#"["2","bass","#))
    }

    @Test
    func codable_roundTrip_namedStrings() throws {
        let entry = try StoredEntrySB(time: 1,
                                      muffle: HarpMuffle(parsing: "D3 A3"),
                                      extras: nil)

        #expect(try codingRoundTrip(entry) == entry)
    }

    @Test
    func codable_roundTrip_withExtras() throws {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: sampleExtras("x"))
        let decoded = try codingRoundTrip(entry)

        #expect(decoded == entry)
        #expect(decoded.extras == sampleExtras("x"))
    }

    @Test
    func equality_ignoresIdentity() {
        let first = StoredEntrySB(time: 2,
                                  muffle: .all,
                                  extras: nil)
        let second = StoredEntrySB(time: 2,
                                   muffle: .all,
                                   extras: nil)

        #expect(first.entryID != second.entryID)
        #expect(first == second)
    }

    @Test
    func inequality_differentExtras() {
        let first = StoredEntrySB(time: 2,
                                  muffle: .all,
                                  extras: nil)
        let second = StoredEntrySB(time: 2,
                                   muffle: .all,
                                   extras: sampleExtras("x"))

        #expect(first != second)
    }

    @Test
    func inequality_differentMuffle() {
        let first = StoredEntrySB(time: 2,
                                  muffle: .all,
                                  extras: nil)
        let second = StoredEntrySB(time: 2,
                                   muffle: .bassWire,
                                   extras: nil)

        #expect(first != second)
    }

    @Test
    func inequality_differentTime() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .all,
                                  extras: nil)

        #expect(entry != entry.moved(to: 3))
    }

    @Test
    func init_emptyExtrasAreDropped() {
        let entry = StoredEntrySB(time: 1,
                                  muffle: .all,
                                  extras: Extras(elements: []))

        #expect(entry.extras == nil)
    }

    @Test
    func init_keepsGivenIdentity() {
        let entryID = EntryID()
        let entry = StoredEntrySB(entryID: entryID,
                                  time: 1,
                                  muffle: .all,
                                  extras: nil)

        #expect(entry.entryID == entryID)
    }

    @Test
    func init_storesValues() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: nil)

        #expect(entry.muffle == .bassWire)
        #expect(entry.time == 2)
    }

    @Test
    func moved_keepsExtras() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: sampleExtras("x"))

        #expect(entry.moved(to: 5).extras == sampleExtras("x"))
    }

    @Test
    func moved_keepsIdentityAndMuffle() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire,
                                  extras: nil)
        let moved = entry.moved(to: 5)

        #expect(moved.entryID == entry.entryID)
        #expect(moved.muffle == .bassWire)
        #expect(moved.time == 5)
    }
}
