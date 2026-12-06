// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct InstrumentIDTests {
}

// MARK: -

extension InstrumentIDTests {
    @Test
    func init_generated() {
        let id1 = InstrumentID()
        let id2 = InstrumentID()

        #expect(id1 != id2)
        #expect(id1.stringValue.hasPrefix("I$"))
        #expect(id1.stringValue.count == 24)
    }

    @Test
    func init_invalid() {
        #expect(InstrumentID(stringValue: "") == nil)
        #expect(InstrumentID(stringValue: "invalid") == nil)
        #expect(InstrumentID(stringValue: "T$" + String(repeating: "A", count: 22)) == nil)
        #expect(InstrumentID(stringValue: "I$" + String(repeating: "A", count: 21)) == nil)
    }

    @Test
    func init_valid() {
        let validString = "I$" + String(repeating: "A", count: 22)

        #expect(InstrumentID(stringValue: validString) != nil)
    }

    @Test
    func isValid() {
        let validString = "I$" + String(repeating: "A", count: 22)

        #expect(InstrumentID.isValid(validString))
        #expect(!InstrumentID.isValid("invalid"))
        #expect(!InstrumentID.isValid("R$short"))
    }
}
