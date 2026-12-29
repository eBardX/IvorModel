// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct ArpeggioRulesHarpChordsTests {
}

// MARK: -

extension ArpeggioRulesHarpChordsTests {
    private typealias HarpChords = ArpeggioRules.HarpChords

    @Test
    func codable() throws {
        #expect(try encodedJSON(HarpChords.flat) == #"{"flat":true}"#)
        #expect(try encodedJSON(HarpChords.lightlyRolled(nil)) == #"{"lightlyRolled":true}"#)

        for harpChords in [HarpChords.flat,
                           .lightlyRolled(nil),
                           .lightlyRolled(.perTone(positiveSeconds(1, 100))),
                           .lightlyRolled(.total(proportion(1, 8)))] {
            #expect(try codingRoundTrip(harpChords) == harpChords)
        }

        for json in [#"{"lightlyRolled":false}"#, #"{"rolled":true}"#, #"{}"#] {
            #expect(throws: DecodingError.self) {
                try decodeJSON(HarpChords.self, json)
            }
        }
    }
}
