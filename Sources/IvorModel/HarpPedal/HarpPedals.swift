// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

/// A complete setting of a pedal harp’s seven pedals, one per letter.
///
/// Each pedal sets every string of its letter, in every octave, to flat, natural or sharp
/// (see ``Position``). A setting is always complete: every letter has a position. It
/// ``covers(_:)`` a pitch when the pitch’s accidental matches its own letter’s pedal;
/// enharmonic strings play no part in coverage, and a double flat or double sharp is never
/// covered.
public struct HarpPedals {

    // MARK: Public Initializers

    /// Creates a setting from a position for each pedal, given in pedal-diagram order.
    ///
    /// - Parameter d:  The D pedal’s position.
    /// - Parameter c:  The C pedal’s position.
    /// - Parameter b:  The B pedal’s position.
    /// - Parameter e:  The E pedal’s position.
    /// - Parameter f:  The F pedal’s position.
    /// - Parameter g:  The G pedal’s position.
    /// - Parameter a:  The A pedal’s position.
    public init(d: Position,
                c: Position,
                b: Position,
                e: Position,
                f: Position,
                g: Position,
                a: Position) {
        self.positions = [c, d, e, f, g, a, b]
    }

    /// Creates the setting that plays a key’s signature: each letter flat, natural or sharp as
    /// the key alters it. An atonal key, which has no signature, gives all naturals.
    ///
    /// - Parameter key:    The key.
    public init(key: Key) {
        var pedals = Self.allNatural

        for pitchClass in key.accidentals {
            if let position = Position(pitchClass.accidental) {
                pedals[letter: pitchClass.letter] = position
            }
        }

        self = pedals
    }

    /// Creates a setting by parsing its plain string representation, returning `nil` if the
    /// string can’t be parsed.
    ///
    /// - Parameter plain:  The plain string representation of the setting (as produced by
    ///                     ``plain``; e.g., `"--^|^--^"`).
    public init?(plain: String) {
        let characters = Array(plain)

        guard characters.count == Self.letters.count + 1,
              characters[Self.leftFootCount] == Self.plainSeparator
        else { return nil }

        var pedals = Self.allNatural

        for (offset, letter) in Self.letters.enumerated() {
            let character = characters[offset < Self.leftFootCount ? offset : offset + 1]

            guard let position = Self.plainPositions[character]
            else { return nil }

            pedals[letter: letter] = position
        }

        self = pedals
    }

    // MARK: Private Initializers

    private init(positions: [Position]) {
        self.positions = positions
    }

    // MARK: Private Instance Properties

    // Indexed by `Pitch.Letter.order - 1`, from C to B.
    private var positions: [Position]
}

// MARK: -

extension HarpPedals {

    // MARK: Public Type Properties

    /// The setting with every pedal natural.
    public static let allNatural = Self(positions: Array(repeating: .natural,
                                                         count: 7))

    /// The seven pedal letters, in pedal-diagram order: D C B for the left foot, then E F G A
    /// for the right.
    public static let letters: [Pitch.Letter] = Foot.left.letters + Foot.right.letters

    // MARK: Public Instance Properties

    /// The plain string representation of this setting: one character per pedal, in
    /// pedal-diagram order, with a `|` between the left foot’s pedals and the right’s.
    ///
    /// Each character shows its pedal’s slot, as Dorico writes pedal diagrams: `^` for flat
    /// (up), `-` for natural (middle) and `v` for sharp (down). E♭ major is `"--^|^--^"`.
    public var plain: String {
        let left = Foot.left.letters.map { Self._plainCharacter(self[letter: $0]) }
        let right = Foot.right.letters.map { Self._plainCharacter(self[letter: $0]) }

        return String(left) + String(Self.plainSeparator) + String(right)
    }

    // MARK: Public Instance Subscripts

    /// Accesses the position of the given letter’s pedal.
    ///
    /// - Parameter letter: The pedal’s letter.
    public subscript(letter letter: Pitch.Letter) -> Position {
        get { positions[letter.order - 1] }
        set { positions[letter.order - 1] = newValue }
    }

    // MARK: Public Instance Methods

    /// Returns the setting that results from applying a set of changes to this one.
    ///
    /// - Parameter changes:    The changes to apply.
    ///
    /// - Returns:  This setting, with each changed pedal moved to its new position.
    public func applying(_ changes: Changes) -> Self {
        var pedals = self

        for (letter, position) in changes.positions {
            pedals[letter: letter] = position
        }

        return pedals
    }

    /// Returns the changes that turn a previous setting into this one.
    ///
    /// - Parameter previous:   The setting before this one.
    ///
    /// - Returns:  The new position of each pedal that differs from `previous`; empty if the
    ///             settings are the same.
    public func changes(from previous: Self) -> Changes {
        var changed: [Pitch.Letter: Position] = [:]

        for letter in Self.letters where self[letter: letter] != previous[letter: letter] {
            changed[letter] = self[letter: letter]
        }

        return Changes(changed)
    }

    /// Returns a Boolean value indicating whether this setting can play a pitch: whether the
    /// pitch’s accidental matches its own letter’s pedal.
    ///
    /// - Parameter pitch:  The pitch, as spelled.
    ///
    /// - Returns:  `true` if the pitch’s letter’s pedal is in the position of its accidental;
    ///             `false` otherwise, and always for a double flat or double sharp.
    public func covers(_ pitch: Pitch) -> Bool {
        Position(pitch.accidental) == self[letter: pitch.letter]
    }

    // MARK: Private Type Properties

    private static let leftFootCount = Foot.left.letters.count

    private static let plainPositions: [Character: Position] = ["^": .flat,
                                                                "-": .natural,
                                                                "v": .sharp]

    private static let plainSeparator: Character = "|"

    // MARK: Private Type Methods

    private static func _plainCharacter(_ position: Position) -> Character {
        switch position {
        case .flat:
            "^"

        case .natural:
            "-"

        case .sharp:
            "v"
        }
    }
}

// MARK: - Codable

extension HarpPedals: Codable {

    // MARK: Public Initializers

    /// Creates a setting by decoding its plain string representation from the provided
    /// decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data isn’t a valid plain string representation
    ///             of a setting.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let plain = try container.decode(String.self)

        guard let pedals = Self(plain: plain)
        else { throw DecodingError.dataCorruptedError(in: container,
                                                      debugDescription: "Invalid harp pedals: \(plain)") }

        self = pedals
    }

    // MARK: Public Instance Methods

    /// Encodes the plain string representation of this setting into the provided encoder.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()

        try container.encode(plain)
    }
}

// MARK: - CustomStringConvertible

extension HarpPedals: CustomStringConvertible {

    // MARK: Public Instance Properties

    /// The setting in harp notation, in pedal-diagram order with a bar between the feet (e.g.,
    /// `"D♮ C♮ B♭ | E♭ F♮ G♮ A♭"`).
    public var description: String {
        let left = Foot.left.letters.map { "\($0)\(self[letter: $0].accidental)" }
        let right = Foot.right.letters.map { "\($0)\(self[letter: $0].accidental)" }

        return (left + ["|"] + right).joined(separator: " ")
    }
}

// MARK: - Equatable

extension HarpPedals: Equatable {
}

// MARK: - Hashable

extension HarpPedals: Hashable {
}

// MARK: - Sendable

extension HarpPedals: Sendable {
}
