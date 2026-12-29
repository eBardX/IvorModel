// © 2026 John Gary Pusey (see LICENSE.md)

/// Options for rendering a work’s ornamentation into plain notes (see
/// ``Work/rendered(options:)``).
public struct RenderingOptions {

    // MARK: Public Initializers

    /// Creates rendering options.
    ///
    /// - Parameter fermataMode:            How fermata holds and caesura pauses are rendered.
    ///                                     Defaults to ``FermataMode/tempoChanges``.
    /// - Parameter letsHarpStringsRing:    Whether harp parts’ notes ring past their written
    ///                                     length, as the strings do. Defaults to `false`.
    /// - Parameter rollsHarpChords:        Whether harp parts’ chords with no arpeggio sign are
    ///                                     lightly rolled. Defaults to `false`.
    /// - Parameter soundsHarpHarmonics:    Whether harp parts’ notes marked as harmonics sound an
    ///                                     octave higher than written. Defaults to `false`.
    public init(fermataMode: FermataMode = .tempoChanges,
                letsHarpStringsRing: Bool = false,
                rollsHarpChords: Bool = false,
                soundsHarpHarmonics: Bool = false) {
        self.fermataMode = fermataMode
        self.letsHarpStringsRing = letsHarpStringsRing
        self.rollsHarpChords = rollsHarpChords
        self.soundsHarpHarmonics = soundsHarpHarmonics
    }

    // MARK: Public Instance Properties

    /// How fermata holds and caesura pauses are rendered.
    public let fermataMode: FermataMode

    /// A Boolean value indicating whether harp parts’ notes ring past their written length, as a
    /// harp’s strings do, for playing a work rather than writing it out.
    ///
    /// A harp part is one in standard pitch with harp pedal entries or muffles, or that plays a
    /// pedal harp. Where its strands or its instrument changes mix a pedal harp with other
    /// instruments, only the notes the harp plays ring.
    ///
    /// A harp string rings until it’s muffled, played again, or its pedal moves, or until it
    /// dies away. So each note’s release moves later, never earlier, to the first of: the next
    /// attack on its string (or of the same sounding pitch on another, which a MIDI player can’t
    /// hold apart from it); a muffle that damps its string; an entry that moves its letter’s
    /// pedal; and its string’s ring time, `HarpPedalRules.ringTime(of:)`, from the part’s rules (see
    /// ``Work/harpPedalRules(partID:)``), measured in seconds after fermata holds. A note that
    /// rings on says how long it was held before that, as ``Extra/heldSeconds``.
    public let letsHarpStringsRing: Bool

    /// A Boolean value indicating whether harp parts’ chords with no arpeggio sign are lightly
    /// rolled, as harpists usually play them, for playing a work rather than writing it out.
    ///
    /// A harp part, and its harp notes, are those ``letsHarpStringsRing`` describes. A chord is
    /// three or more of them, at different pitches, that share an attack in any of the part’s
    /// strands, and is left alone if any has an arpeggio or is under a bracket (see
    /// ``Extra/nonArpeggio``). It rolls up very fast, with the first
    /// note on the beat and each held to its end, unless the part’s or work’s
    /// ``ArpeggioRules/harpChords`` says otherwise.
    public let rollsHarpChords: Bool

    /// A Boolean value indicating whether harp parts’ notes marked as harmonics (see
    /// ``Extra/harmonic``) sound an octave higher than written, as they do on a harp, for playing
    /// a work, or for writing it where only the sounding pitch can be given.
    ///
    /// A harp part, and its harp notes, are those ``letsHarpStringsRing`` describes, but in any
    /// pitch notation, so a work converted from standard pitch sounds its harmonics too; in
    /// keyboard pitch, an octave is twelve keys. The string plucked is still the written one, so
    /// its pedal, its muffles and its ring time are too. A note too high to raise is left as
    /// written.
    public let soundsHarpHarmonics: Bool
}

// MARK: - Equatable

extension RenderingOptions: Equatable {
}

// MARK: - Sendable

extension RenderingOptions: Sendable {
}
