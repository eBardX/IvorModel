// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct PitchClassHarpPedalingTests {
}

// MARK: -

extension PitchClassHarpPedalingTests {
    @Test(arguments: [("E♯4", ["F4"]),
                      ("F4", ["E♯4"]),
                      ("F♯4", ["G♭4"]),
                      ("B4", ["C♭4"]),
                      ("C4", ["B♯4"]),
                      ("D4", []),
                      ("E𝄪4", ["G♭4", "F♯4"])] as [(Pitch, [Pitch])])
    func otherPedalSpellings_nameTheSameKeys(pitch: Pitch,
                                             expected: [Pitch]) {
        #expect(pitch.pitchClass.otherPedalSpellings == expected.map(\.pitchClass))
    }
}
