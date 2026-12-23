// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct HarpPedalTableStoredEntryTests {
}

// MARK: -

extension HarpPedalTableStoredEntryTests {
    private typealias StoredEntrySB = HarpPedalTable<ScoreTime>.StoredEntry

    @Test
    func codable_decodingGivesAFreshIdentity() throws {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)
        let decoded = try codingRoundTrip(entry)

        #expect(decoded == entry)
        #expect(decoded.entryID != entry.entryID)
    }

    @Test
    func codable_roundTrip_withExtras() throws {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: HarpPedalFixture.extras)

        #expect(try codingRoundTrip(entry) == entry)
    }

    @Test
    func codable_withoutExtrasEncodesTimeAndPedals() throws {
        let entry = StoredEntrySB(time: 0,
                                  pedals: .allNatural,
                                  extras: nil)

        #expect(try encodedJSON(entry) == #"["0","---|----"]"#)
    }

    @Test
    func equality_ignoresIdentity() {
        let first = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)
        let second = StoredEntrySB(time: 2,
                                   pedals: HarpPedalFixture.fSharp,
                                   extras: nil)

        #expect(first.entryID != second.entryID)
        #expect(first == second)
    }

    @Test
    func inequality_differentTime() {
        let first = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)

        #expect(first != first.moved(to: 3))
    }

    @Test
    func init_emptyExtrasAreDropped() {
        let entry = StoredEntrySB(time: 0,
                                  pedals: .allNatural,
                                  extras: Extras(elements: []))

        #expect(entry.extras == nil)
    }

    @Test
    func init_keepsGivenIdentity() {
        let entryID = EntryID()
        let entry = StoredEntrySB(entryID: entryID,
                                  time: 1,
                                  pedals: HarpPedalFixture.bFlat,
                                  extras: nil)

        #expect(entry.entryID == entryID)
    }

    @Test
    func init_storesValues() {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: HarpPedalFixture.extras)

        #expect(entry.extras == HarpPedalFixture.extras)
        #expect(entry.pedals == HarpPedalFixture.fSharp)
        #expect(entry.time == 2)
    }

    @Test
    func moved_keepsIdentitySettingAndExtras() {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: HarpPedalFixture.extras)
        let moved = entry.moved(to: 5)

        #expect(moved.entryID == entry.entryID)
        #expect(moved.extras == HarpPedalFixture.extras)
        #expect(moved.pedals == HarpPedalFixture.fSharp)
        #expect(moved.time == 5)
    }

    @Test
    func repeats_differentExtras() {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)
        let other = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: HarpPedalFixture.extras)

        #expect(!entry.repeats(other))
    }

    @Test
    func repeats_differentSetting() {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)
        let other = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.bFlat,
                                  extras: nil)

        #expect(!entry.repeats(other))
    }

    @Test
    func repeats_sameSettingAtAnotherTime() {
        let entry = StoredEntrySB(time: 2,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)
        let other = StoredEntrySB(time: 6,
                                  pedals: HarpPedalFixture.fSharp,
                                  extras: nil)

        #expect(entry.repeats(other))
    }
}
