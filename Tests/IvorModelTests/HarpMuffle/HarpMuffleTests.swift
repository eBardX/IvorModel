// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTuning
import Testing

struct HarpMuffleTests {
}

// MARK: -

extension HarpMuffleTests {
    @Test
    func codable_roundTripsAsItsText() throws {
        let muffle = try HarpMuffle(parsing: "A3 D3")

        #expect(try encodedJSON(muffle) == "\"D3 A3\"")
        #expect(try codingRoundTrip(muffle) == muffle)
        #expect(try codingRoundTrip(HarpMuffle.bassWire) == .bassWire)
        #expect(throws: DecodingError.self) { try decodeJSON(HarpMuffle.self, "\"\"") }
    }

    @Test
    func covers_all_coversEveryString() {
        #expect(HarpMuffle.all.covers(HarpString(.c7), wireStringTop: .f2))
        #expect(HarpMuffle.all.covers(HarpString(.c1), wireStringTop: .f2))
    }

    @Test
    func covers_bassWire_followsTheWireStringTop() {
        #expect(HarpMuffle.bassWire.covers(HarpString(.f2), wireStringTop: .f2))
        #expect(HarpMuffle.bassWire.covers(HarpString(Pitch("C♭1")), wireStringTop: .f2))
        #expect(!HarpMuffle.bassWire.covers(HarpString(.g2), wireStringTop: .f2))
        #expect(HarpMuffle.bassWire.covers(HarpString(.g2), wireStringTop: .g2))
    }

    @Test
    func covers_range_isInclusive() throws {
        let muffle = try HarpMuffle(parsing: "C2–G2")

        #expect(muffle.covers(HarpString(.c2), wireStringTop: .f2))
        #expect(muffle.covers(HarpString(.g2), wireStringTop: .f2))
        #expect(!muffle.covers(HarpString(.b1), wireStringTop: .f2))
        #expect(!muffle.covers(HarpString(.a2), wireStringTop: .f2))
    }

    @Test
    func covers_strings_onlyThoseNamed() throws {
        let muffle = try HarpMuffle(parsing: "D3 A3")

        #expect(muffle.covers(HarpString(Pitch("D♭3")), wireStringTop: .f2))
        #expect(!muffle.covers(HarpString(.e3), wireStringTop: .f2))
        #expect(!muffle.covers(HarpString(.d4), wireStringTop: .f2))
    }

    @Test
    func initParsing_cases() throws {
        #expect(try HarpMuffle(parsing: "all") == .all)
        #expect(try HarpMuffle(parsing: "bass") == .bassWire)
        #expect(try HarpMuffle(parsing: "C2–G2") == .range(HarpString(.c2)...HarpString(.g2)))
        #expect(try HarpMuffle(parsing: "D3 A3") == .strings([HarpString(.d3), HarpString(.a3)]))
    }

    @Test(arguments: [("all", "all"),
                      ("ALL", "all"),
                      (" bass ", "bass"),
                      ("C2–G2", "C2–G2"),
                      ("G2-C2", "C2–G2"),
                      ("C2 – G2", "C2–G2"),
                      ("C-1-C0", "C-1–C0"),
                      ("A3 D3", "D3 A3"),
                      ("D3, A3, D3", "D3 A3"),
                      ("D3", "D3")])
    func initParsing_readsEachFlavor(text: String,
                                     description: String) throws {
        #expect(try HarpMuffle(parsing: text).description == description)
    }

    @Test(arguments: [("", HarpMuffle.ParseError.empty),
                      ("  ", .empty),
                      ("D♭3", .accidental("D♭3")),
                      ("D3 F♯3", .accidental("F♯3")),
                      ("C2–G♯2", .accidental("G♯2")),
                      ("dolce", .unknownToken("dolce")),
                      ("C2–", .unknownToken("")),
                      ("C2–G2–A2", .unknownToken("G2–A2"))])
    func initParsing_throws(text: String,
                            error: HarpMuffle.ParseError) {
        #expect(throws: error) { try HarpMuffle(parsing: text) }
    }

    @Test
    func mappingStrings_movesNamedStringsOnly() throws {
        let up = { (string: HarpString) -> HarpString? in
            Pitch.Octave(intValue: string.octave.intValue + 1).map { HarpString(letter: string.letter, octave: $0) }
        }
        let none = { (_: HarpString) -> HarpString? in nil }

        #expect(try HarpMuffle(parsing: "D3 A3").mappingStrings(up) == HarpMuffle(parsing: "D4 A4"))
        #expect(try HarpMuffle(parsing: "C2–G2").mappingStrings(up) == HarpMuffle(parsing: "C3–G3"))
        #expect(HarpMuffle.all.mappingStrings(none) == .all)
        #expect(HarpMuffle.bassWire.mappingStrings(none) == .bassWire)
        #expect(try HarpMuffle(parsing: "D3").mappingStrings(none) == nil)
    }

    @Test
    func mappingStrings_putsAnInvertedRangeBackInOrder() throws {
        let mirror = { (string: HarpString) -> HarpString? in
            string == HarpString(.c2) ? HarpString(.g2) : HarpString(.c2)
        }

        #expect(try HarpMuffle(parsing: "C2–G2").mappingStrings(mirror) == HarpMuffle(parsing: "C2–G2"))
    }
}
