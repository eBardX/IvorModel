// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct PitchHarpPedalingTests {
}

// MARK: -

extension PitchHarpPedalingTests {
    @Test(arguments: [("E♯4", ["F4"]),
                      ("F4", ["E♯4"]),
                      ("F♯4", ["G♭4"]),
                      ("B3", ["C♭4"]),
                      ("C♭4", ["B3"]),
                      ("C4", ["B♯3"]),
                      ("B♯3", ["C4"]),
                      ("D4", []),
                      ("G4", []),
                      ("A4", []),
                      ("F𝄪4", ["G4"]),
                      ("E𝄪4", ["G♭4", "F♯4"]),
                      ("C𝄫4", ["B♭3", "A♯3"]),
                      ("B𝄪3", ["D♭4", "C♯4"])] as [(Pitch, [Pitch])])
    func otherPedalSpellings_nameTheSameKey(pitch: Pitch,
                                            expected: [Pitch]) {
        let converter = StandardToKeyboardPitchConverter()

        #expect(pitch.otherPedalSpellings == expected)
        #expect(Set(converter.convert(expected + [pitch])).count == 1)
    }

    @Test
    func respelled_asAnotherKey_isNil() {
        #expect(Pitch.c4.respelled(as: PitchClass(letter: .d, accidental: .flat)) == nil)
    }
}
