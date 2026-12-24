// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument

internal import IvorTuning

extension Instrument.Profile {

    // MARK: Public Instance Methods

    /// Returns a Boolean value indicating whether a staff with the given clef shows this
    /// instrument’s notes at sounding pitch, though the instrument transposes.
    ///
    /// Some clefs already say the octave an instrument sounds lower by, so its notes aren’t
    /// written an octave up as well. For an instrument whose only transposition is an octave
    /// down, that’s a treble clef with an 8 below it; for a voice, any clef but the treble. A
    /// double bass’s bass clef is an ordinary one, read an octave up.
    ///
    /// - Parameter clef:   The clef of the staff.
    ///
    /// - Returns:  `true` if the notes read at sounding pitch; `false` if the instrument’s
    ///             transposition applies as usual, or it has none.
    public func readsAtPitch(in clef: Instrument.Clef) -> Bool {
        guard let interval = transposition?.interval,
              interval.direction == .descending,
              interval.interval.size.intValue == 8,
              transposition?.semitones == -12
        else { return false }

        return clef == .treble8vb || (family == .voice && clef != .treble)
    }
}
