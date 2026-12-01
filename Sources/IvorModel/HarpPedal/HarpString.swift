// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

/// One string of a pedal harp: a letter and an octave, as spelled.
///
/// A string has no accidental of its own: its pedal decides whether it sounds flat, natural or
/// sharp. So C♭4, C4 and C♯4 are all played on the C4 string, and B♯3, though it sounds as C4,
/// on the B3 string. Strings are ordered from the lowest up.
public struct HarpString {

    // MARK: Public Initializers

    /// Creates the string a pitch is played on: its letter and octave, as spelled.
    ///
    /// - Parameter pitch:  The pitch.
    public init(_ pitch: Pitch) {
        self.init(letter: pitch.letter,
                  octave: pitch.octave)
    }

    /// Creates a string from its letter and octave.
    ///
    /// - Parameter letter: The string’s letter.
    /// - Parameter octave: The string’s octave.
    public init(letter: Pitch.Letter,
                octave: Pitch.Octave) {
        self.letter = letter
        self.octave = octave
    }

    /// Creates a string by parsing its plain string representation, returning `nil` if the
    /// string can’t be parsed.
    ///
    /// - Parameter plain:  A letter followed by an octave number, with no accidental (as produced
    ///                     by ``description``; e.g., `"D3"`).
    public init?(plain: String) {
        guard let pitch = Pitch(plain: plain),
              pitch.accidental == .natural
        else { return nil }

        let string = Self(pitch)

        //
        // `Pitch` also reads an explicit natural sign (`D♮3`), which a string doesn't have.
        //
        guard string.description == plain
        else { return nil }

        self = string
    }

    // MARK: Public Instance Properties

    /// The string’s letter.
    public let letter: Pitch.Letter

    /// The string’s octave.
    public let octave: Pitch.Octave
}

// MARK: -

extension HarpString {

    // MARK: Public Instance Properties

    /// The string’s natural pitch: what it sounds with its pedal natural.
    public var pitch: Pitch {
        Pitch(pitchClass: PitchClass(letter: letter,
                                     accidental: .natural),
              octave: octave)
    }
}

// MARK: - Codable

extension HarpString: Codable {

    // MARK: Public Initializers

    /// Creates a string by decoding its plain string representation from the provided decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data isn’t a valid plain string representation
    ///             of a string.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let plain = try container.decode(String.self)

        guard let string = Self(plain: plain)
        else { throw DecodingError.dataCorruptedError(in: container,
                                                      debugDescription: "Invalid harp string: \(plain)") }

        self = string
    }

    // MARK: Public Instance Methods

    /// Encodes the plain string representation of this string into the provided encoder.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()

        try container.encode(description)
    }
}

// MARK: - Comparable

extension HarpString: Comparable {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether the left string is lower than the right.
    ///
    /// - Parameter lhs:    The left-hand string.
    /// - Parameter rhs:    The right-hand string.
    ///
    /// - Returns:  `true` if `lhs` is a lower string than `rhs`.
    public static func < (lhs: Self,
                          rhs: Self) -> Bool {
        (lhs.octave.intValue, lhs.letter.order) < (rhs.octave.intValue, rhs.letter.order)
    }
}

// MARK: - CustomStringConvertible

extension HarpString: CustomStringConvertible {

    // MARK: Public Instance Properties

    /// The string’s letter and octave (e.g., `"D3"`).
    public var description: String {
        "\(letter)\(octave.intValue)"
    }
}

// MARK: - Hashable

extension HarpString: Hashable {
}

// MARK: - Sendable

extension HarpString: Sendable {
}
