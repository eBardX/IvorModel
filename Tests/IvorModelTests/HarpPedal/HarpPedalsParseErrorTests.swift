// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct HarpPedalsParseErrorTests {
}

// MARK: -

extension HarpPedalsParseErrorTests {
    @Test
    func category() {
        #expect(HarpPedals.ParseError.empty.category != nil)
    }

    @Test
    func message_conflictingPositions() {
        let msg = HarpPedals.ParseError.conflictingPositions(.d).message

        #expect(msg.contains("Conflicting"))
        #expect(msg.contains("D"))
    }

    @Test
    func message_empty() {
        let msg = HarpPedals.ParseError.empty.message

        #expect(msg.contains("No harp pedal changes"))
    }

    @Test
    func message_unknownToken() {
        let msg = HarpPedals.ParseError.unknownToken("H♯").message

        #expect(msg.contains("H♯"))
    }
}
