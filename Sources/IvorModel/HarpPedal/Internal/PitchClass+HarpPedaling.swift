// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTuning

extension PitchClass {

    // MARK: Internal Instance Properties

    //
    // The other pitch classes a harp's pedals can play that name the same piano keys.
    //
    internal var otherPedalSpellings: [PitchClass] {
        Pitch(pitchClass: self,
              octave: Pitch.c4.octave).otherPedalSpellings.map(\.pitchClass)
    }
}
