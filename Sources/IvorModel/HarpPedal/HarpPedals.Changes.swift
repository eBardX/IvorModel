// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

extension HarpPedals {

    // MARK: Public Nested Types

    /// A set of harp pedal changes: a new position for each of some pedals, at most one per
    /// letter.
    ///
    /// Changes are what a harpist reads between full pedal settings, such as `F♯ G♭`. They’re
    /// computed from two settings (``HarpPedals/changes(from:)``) or parsed from text
    /// (``init(parsing:)``), and applied to a setting with ``HarpPedals/applying(_:)``. Their
    /// ``letters`` are always in pedal-diagram order (D C B E F G A).
    public struct Changes {

        // MARK: Public Initializers

        /// Creates a set of changes from a new position for each of some pedals.
        ///
        /// - Parameter positions:  The new position of each changed pedal, by letter. Defaults
        ///                         to no changes.
        public init(_ positions: [Pitch.Letter: Position] = [:]) {
            self.positions = positions
        }

        /// Creates a set of changes by parsing text such as `F♯ G♭` or `d, eb`.
        ///
        /// The text is split into tokens on whitespace and commas. Each token is a letter, in
        /// either case, with an optional sign: `♭` or `b` for flat, `♮` for natural, `♯` or `#`
        /// for sharp. A letter alone is natural. A letter may appear more than once only with
        /// the same position each time.
        ///
        /// - Parameter text:   The text to parse.
        ///
        /// - Throws:   ``HarpPedals/ParseError/empty`` if `text` has no tokens,
        ///             ``HarpPedals/ParseError/unknownToken(_:)`` for a token that isn’t a
        ///             change, and ``HarpPedals/ParseError/conflictingPositions(_:)`` for a
        ///             letter given two different positions.
        public init(parsing text: String) throws(ParseError) {
            let tokens = text.split { $0.isWhitespace || $0 == "," }

            guard !tokens.isEmpty
            else { throw .empty }

            var positions: [Pitch.Letter: Position] = [:]

            for token in tokens {
                guard let (letter, position) = Self._parseToken(token)
                else { throw .unknownToken(String(token)) }

                if let existing = positions[letter],
                   existing != position {
                    throw .conflictingPositions(letter)
                }

                positions[letter] = position
            }

            self.init(positions)
        }

        // MARK: Internal Instance Properties

        internal let positions: [Pitch.Letter: Position]
    }
}

// MARK: -

extension HarpPedals.Changes {

    // MARK: Public Instance Properties

    /// The number of pedals changed.
    public var count: Int {
        positions.count
    }

    /// A Boolean value indicating whether no pedal is changed.
    public var isEmpty: Bool {
        positions.isEmpty
    }

    /// The letters of the changed pedals, in pedal-diagram order (D C B E F G A).
    public var letters: [Pitch.Letter] {
        HarpPedals.letters.filter { positions[$0] != nil }
    }

    // MARK: Public Instance Subscripts

    /// Returns the new position of the given letter’s pedal, or `nil` if that pedal isn’t
    /// changed.
    ///
    /// - Parameter letter: The pedal’s letter.
    public subscript(letter letter: Pitch.Letter) -> HarpPedals.Position? {
        positions[letter]
    }

    // MARK: Public Instance Methods

    /// Returns the letters of the changed pedals that one foot works, in pedal-diagram order.
    ///
    /// - Parameter foot:   The foot.
    ///
    /// - Returns:  The changed letters among that foot’s ``HarpPedals/Foot/letters``.
    public func letters(on foot: HarpPedals.Foot) -> [Pitch.Letter] {
        foot.letters.filter { positions[$0] != nil }
    }

    // MARK: Private Type Methods

    private static func _parseToken(_ token: Substring) -> (Pitch.Letter, HarpPedals.Position)? {
        guard let first = token.first,
              let letter = try? Pitch.Letter(stringValue: String(first))
        else { return nil }

        switch token.dropFirst() {
        case "",
             "♮":
            return (letter, .natural)

        case "♭",
             "b":
            return (letter, .flat)

        case "#",
             "♯":
            return (letter, .sharp)

        default:
            return nil
        }
    }
}

// MARK: - CustomStringConvertible

extension HarpPedals.Changes: CustomStringConvertible {

    // MARK: Public Instance Properties

    /// The changes in harp notation, in pedal-diagram order (e.g., `"C♮ F♯ G♭"`), or an empty
    /// string if no pedal is changed.
    public var description: String {
        letters.compactMap { letter in
            positions[letter].map { "\(letter)\($0.accidental)" }
        }
        .joined(separator: " ")
    }
}

// MARK: - Equatable

extension HarpPedals.Changes: Equatable {
}

// MARK: - Hashable

extension HarpPedals.Changes: Hashable {
}

// MARK: - Sendable

extension HarpPedals.Changes: Sendable {
}
