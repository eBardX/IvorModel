// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct PauseTests {
}

// MARK: -

extension PauseTests {
    @Test
    func codable_encodesOneCase() throws {
        let pause = Pause<ScoreTime>.seconds(positiveSeconds(2))

        #expect(try encodedJSON(pause).hasPrefix(#"{"seconds":"#))
        #expect(try codingRoundTrip(pause) == pause)
        #expect(try codingRoundTrip(Pause<ScoreTime>.added(positiveDur(1, 4))) == .added(positiveDur(1, 4)))
    }

    @Test(arguments: [#"{}"#, #"{"rest":1}"#])
    func codable_rejectsInvalid(_ json: String) {
        #expect(throws: DecodingError.self) {
            try decodeJSON(Pause<ScoreTime>.self, json)
        }
    }

    @Test
    func codable_rejectsZeroLength() throws {
        let json = try #"{"added":"# + encodedJSON(ScoreDuration.zero) + "}"

        #expect(throws: DecodingError.self) {
            try decodeJSON(Pause<ScoreTime>.self, json)
        }
    }

    @Test
    func hashable() {
        #expect(Set([Pause<ScoreTime>.seconds(positiveSeconds(2)), .seconds(positiveSeconds(2)), .added(positiveDur(1))]).count == 2)
    }

    @Test
    func scaled_scalesOnlyTheWorksOwnTime() {
        #expect(Pause<ScoreTime>.added(positiveDur(1, 4)).scaled(by: 2) == .added(positiveDur(1, 2)))
        #expect(Pause<ScoreTime>.seconds(positiveSeconds(2)).scaled(by: 2) == .seconds(positiveSeconds(2)))
        #expect(Pause<ScoreTime>.added(positiveDur(1, 4)).scaled(by: 0) == nil)
    }
}
