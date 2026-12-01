// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct HarpMuffleParseErrorTests {
}

// MARK: -

extension HarpMuffleParseErrorTests {
    @Test
    func category() {
        #expect(HarpMuffle.ParseError.empty.category != nil)
    }

    @Test(arguments: [(HarpMuffle.ParseError.accidental("D♭3"), "A harp string has no accidental: D♭3"),
                      (.empty, "No harp muffle given"),
                      (.unknownToken("x"), "Unknown harp string: x")])
    func message(error: HarpMuffle.ParseError,
                 message: String) {
        #expect(error.message == message)
    }
}
