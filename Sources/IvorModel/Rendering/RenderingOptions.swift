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
    public init(fermataMode: FermataMode = .tempoChanges,
                letsHarpStringsRing: Bool = false) {
        self.fermataMode = fermataMode
        self.letsHarpStringsRing = letsHarpStringsRing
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
    /// pedal; and its ring time, `HarpPedalRules.wireRingTime` for a bass wire string and
    /// `HarpPedalRules.gutRingTime` for any other, from the part’s rules (see
    /// ``Work/harpPedalRules(partID:)``), measured in seconds after fermata holds.
    public let letsHarpStringsRing: Bool
}

// MARK: - Equatable

extension RenderingOptions: Equatable {
}

// MARK: - Sendable

extension RenderingOptions: Sendable {
}
