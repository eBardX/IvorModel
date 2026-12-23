// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct NoteTableAmountTests {
}

// MARK: -

extension NoteTableAmountTests {
    @Test
    func codable_encodesOneCase() throws {
        let share = ScoreNotes.Amount.share(proportion(1, 2))

        #expect(try encodedJSON(share).hasPrefix(#"{"share":"#))
        #expect(try codingRoundTrip(share) == share)
        #expect(try codingRoundTrip(ScoreNotes.Amount.duration(positiveDur(1, 16))) == .duration(positiveDur(1, 16)))
    }

    @Test(arguments: [#"{}"#, #"{"portion":1}"#, #"{"share":2}"#])
    func codable_rejectsInvalid(_ json: String) {
        #expect(throws: DecodingError.self) {
            try decodeJSON(ScoreNotes.Amount.self, json)
        }
    }

    @Test
    func hashable() {
        #expect(Set([ScoreNotes.Amount.share(proportion(1, 2)), .share(proportion(1, 2)), .duration(positiveDur(1, 8))]).count == 2)
    }

    @Test
    func scaled_scalesOnlyDurations() {
        #expect(ScoreNotes.Amount.duration(positiveDur(1, 16)).scaled(by: 2) == .duration(positiveDur(1, 8)))
        #expect(ScoreNotes.Amount.share(proportion(1, 2)).scaled(by: 2) == .share(proportion(1, 2)))
        #expect(ScoreNotes.Amount.duration(positiveDur(1, 16)).scaled(by: 0) == nil)
    }
}
