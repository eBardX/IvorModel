// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTuning
import Testing

struct HarpStringTests {
}

// MARK: -

extension HarpStringTests {
    @Test
    func codable_roundTripsAsItsText() throws {
        let string = HarpString(.d3)

        #expect(try encodedJSON(string) == "\"D3\"")
        #expect(try codingRoundTrip(string) == string)
        #expect(throws: DecodingError.self) { try decodeJSON(HarpString.self, "\"D♭3\"") }
    }

    @Test
    func comparable_ordersFromTheLowestString() {
        let strings = [HarpString(.c4), HarpString(.b3), HarpString(.d3), HarpString(.c3)]

        #expect(strings.sorted().map(\.description) == ["C3", "D3", "B3", "C4"])
    }

    @Test
    func init_pitch_takesItsLetterAndOctaveAsSpelled() {
        #expect(HarpString(Pitch("C♭4")) == HarpString(.c4))
        #expect(HarpString(Pitch("B♯3")).description == "B3")
    }

    @Test(arguments: [("D3", "D3"), ("C-1", "C-1"), ("B9", "B9")])
    func initPlain_readsALetterAndOctave(plain: String,
                                         description: String) throws {
        #expect(try #require(HarpString(plain: plain)).description == description)
    }

    @Test(arguments: ["D♭3", "D♯3", "D♮3", "D", "3", "H3", "", "D3 "])
    func initPlain_rejects(plain: String) {
        #expect(HarpString(plain: plain) == nil)
    }

    @Test
    func pitch_isTheNaturalPitch() {
        #expect(HarpString(Pitch("F♯2")).pitch == .f2)
    }
}
