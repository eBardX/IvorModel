// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import Testing

struct HarpMuffleReachTests {
}

// MARK: -

extension HarpMuffleReachTests {
    @Test(arguments: ["C4 C5 C6", "C4 F5", "B3 E5", "A3 D5", "C4 D4 E4 F4 G4"])
    func isPlayable_notBeyondATenthOrFourStrings(text: String) throws {
        #expect(try !HarpMuffle(parsing: text).isPlayable)
    }

    @Test(arguments: ["D3", "C4 C5", "C4 G4 C5", "C4 E4 G4 C5", "C4 E5", "B3 D5", "A3 C5", "all", "bass", "C2–G6"])
    func isPlayable_withinOneHand(text: String) throws {
        #expect(try HarpMuffle(parsing: text).isPlayable)
    }

    @Test(arguments: [("C4 E4 G4 C5", "", "", "C4 E4 G4 C5"),
                      ("F3 F4 F5", "", "", "F3 F4"),
                      ("B2 B5", "", "", "B2"),
                      ("F2 F4 F5", "", "F2", "F2"),
                      ("C4 D4 E4 F4 G4", "", "", "C4 D4 E4 F4"),
                      ("C5 C6", "C4", "", "C5"),
                      ("C6", "C4 C5", "", ""),
                      ("D4 E4", "C4 G4 C5", "", "D4"),
                      ("C5", "C4 C6", "", ""),
                      ("", "", "", "")])
    func reachableStrings(ringing: String,
                          held: String,
                          preferred: String,
                          expected: String) throws {
        #expect(try HarpMuffle.reachableStrings(harpStrings(ringing),
                                                with: harpStrings(held),
                                                preferring: harpStrings(preferred)) == harpStrings(expected))
    }
}
