// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

extension Pitch {

    // MARK: Internal Instance Properties

    //
    // The other spellings of this pitch that a harp's pedals can play, flats before naturals before
    // sharps: F for E♯, C♭4 for B3. D, G and A have none.
    //
    internal var otherPedalSpellings: [Pitch] {
        [Pitch.Accidental.flat, .natural, .sharp].flatMap { accidental in
            HarpPedals.letters.compactMap { letter in
                let pitch = respelled(as: PitchClass(letter: letter, accidental: accidental))

                return pitch == self ? nil : pitch
            }
        }
    }

    // MARK: Internal Instance Methods

    //
    // This pitch spelled as `pitchClass`, naming the same piano key, or `nil` if that's another
    // key, or an octave there's no pitch in.
    //
    internal func respelled(as pitchClass: PitchClass) -> Pitch? {
        let semitones = Self._semitones(self.pitchClass) - Self._semitones(pitchClass)

        guard semitones.isMultiple(of: 12),
              let octave = Pitch.Octave(intValue: octave.intValue + semitones / 12)
        else { return nil }

        return Pitch(pitchClass: pitchClass,
                     octave: octave)
    }

    // MARK: Private Type Methods

    //
    // How far `pitchClass` is above the C of its octave, in semitones: below it for C♭, an octave
    // above for B♯.
    //
    private static func _semitones(_ pitchClass: PitchClass) -> Int {
        let natural = switch pitchClass.letter {
        case .a:
            9

        case .b:
            11

        case .c:
            0

        case .d:
            2

        case .e:
            4

        case .f:
            5

        case .g:
            7
        }

        return switch pitchClass.accidental {
        case .doubleFlat:
            natural - 2

        case .doubleSharp:
            natural + 2

        case .flat:
            natural - 1

        case .natural:
            natural

        case .sharp:
            natural + 1
        }
    }
}
