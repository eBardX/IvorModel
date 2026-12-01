// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct HarpMuffleTableStoredEntryTests {
}

// MARK: -

extension HarpMuffleTableStoredEntryTests {
    private typealias StoredEntrySB = HarpMuffleTable<BeatTime>.StoredEntry

    @Test
    func codable_decodingGivesAFreshIdentity() throws {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire)
        let decoded = try codingRoundTrip(entry)

        #expect(decoded == entry)
        #expect(decoded.entryID != entry.entryID)
    }

    @Test
    func codable_encodesTimeAndMuffleText() throws {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire)

        #expect(try encodedJSON(entry) == #"["2","bass"]"#)
    }

    @Test
    func codable_roundTrip_namedStrings() throws {
        let entry = try StoredEntrySB(time: 1,
                                      muffle: HarpMuffle(parsing: "D3 A3"))

        #expect(try codingRoundTrip(entry) == entry)
    }

    @Test
    func equality_ignoresIdentity() {
        let first = StoredEntrySB(time: 2,
                                  muffle: .all)
        let second = StoredEntrySB(time: 2,
                                   muffle: .all)

        #expect(first.entryID != second.entryID)
        #expect(first == second)
    }

    @Test
    func inequality_differentMuffle() {
        let first = StoredEntrySB(time: 2,
                                  muffle: .all)
        let second = StoredEntrySB(time: 2,
                                   muffle: .bassWire)

        #expect(first != second)
    }

    @Test
    func inequality_differentTime() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .all)

        #expect(entry != entry.moved(to: 3))
    }

    @Test
    func init_keepsGivenIdentity() {
        let entryID = EntryID()
        let entry = StoredEntrySB(entryID: entryID,
                                  time: 1,
                                  muffle: .all)

        #expect(entry.entryID == entryID)
    }

    @Test
    func init_storesValues() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire)

        #expect(entry.muffle == .bassWire)
        #expect(entry.time == 2)
    }

    @Test
    func moved_keepsIdentityAndMuffle() {
        let entry = StoredEntrySB(time: 2,
                                  muffle: .bassWire)
        let moved = entry.moved(to: 5)

        #expect(moved.entryID == entry.entryID)
        #expect(moved.muffle == .bassWire)
        #expect(moved.time == 5)
    }
}
