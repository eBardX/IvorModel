// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

/// A harp muffle: the strings a harpist damps with the hands at a moment, to stop them ringing.
///
/// Harp strings ring long after their written length, and the bass wire strings longest of all.
/// A pedal moved while a string of its letter still rings makes its disc buzz against the string,
/// so a muffle before a pedal change is the usual remedy (see
/// ``Work/harpPedalIssues(partID:rules:)``).
///
/// A muffle’s text form, which ``init(parsing:)`` reads and ``description`` writes, is `all`,
/// `bass`, a range such as `C2–G2`, or strings such as `D3 A3`.
public enum HarpMuffle {
    /// Every string, damped with both hands.
    case all

    /// The bass wire strings: those at or below ``HarpPedalRules/wireStringTop``, whatever the
    /// rules in use make it.
    case bassWire

    /// Every string from the lower bound to the upper, inclusive.
    case range(ClosedRange<HarpString>)

    /// The given strings only, such as those of a note just played.
    case strings(Set<HarpString>)

    // MARK: Public Initializers

    /// Creates a muffle by parsing its text form.
    ///
    /// The text is `all` or `bass` (in either case); a range, two strings separated by an en
    /// dash or a hyphen (`C2–G2`, `C2-G2`, either way around); or strings separated by
    /// whitespace or commas (`D3 A3`, `D3, A3`). A string is a letter and an octave number, with
    /// no accidental.
    ///
    /// - Parameter text:   The text to parse.
    ///
    /// - Throws:   ``HarpMuffle/ParseError/empty`` if `text` has nothing in it;
    ///             ``HarpMuffle/ParseError/accidental(_:)`` for a string given with an
    ///             accidental; ``HarpMuffle/ParseError/unknownToken(_:)`` for anything else that
    ///             isn’t a string, or a range that isn’t two strings.
    public init(parsing text: String) throws(ParseError) {
        let trimmed = Self._trimmed(text)

        guard !trimmed.isEmpty
        else { throw .empty }

        switch trimmed.lowercased() {
        case Self.allText:
            self = .all

        case Self.bassText:
            self = .bassWire

        default:
            if let (low, high) = Self._rangeBounds(trimmed) {
                let lowString = try Self._string(low)
                let highString = try Self._string(high)

                self = .range(min(lowString, highString)...max(lowString, highString))
            } else {
                var strings: Set<HarpString> = []

                for token in trimmed.split(whereSeparator: { $0.isWhitespace || $0 == "," }) {
                    try strings.insert(Self._string(String(token)))
                }

                self = .strings(strings)
            }
        }
    }
}

// MARK: -

extension HarpMuffle {

    // MARK: Public Instance Methods

    /// Returns a Boolean value indicating whether this muffle damps a string.
    ///
    /// - Parameter string:         The string.
    /// - Parameter wireStringTop:  The highest bass wire string’s pitch, as in
    ///                             ``HarpPedalRules/wireStringTop``.
    ///
    /// - Returns:  `true` if this muffle damps `string`.
    public func covers(_ string: HarpString,
                       wireStringTop: Pitch) -> Bool {
        switch self {
        case .all:
            true

        case .bassWire:
            string <= HarpString(wireStringTop)

        case let .range(range):
            range.contains(string)

        case let .strings(strings):
            strings.contains(string)
        }
    }

    // MARK: Internal Instance Methods

    //
    // This muffle with each string it names mapped by `transform`, as a pitch transform maps the
    // notes played on them; `nil` if any can't be. A muffle that names no strings is unchanged.
    // A range is put back in order, since an inversion turns it upside down.
    //
    internal func mappingStrings(_ transform: (HarpString) -> HarpString?) -> Self? {
        switch self {
        case .all,
             .bassWire:
            return self

        case let .range(range):
            guard let low = transform(range.lowerBound),
                  let high = transform(range.upperBound)
            else { return nil }

            return .range(min(low, high)...max(low, high))

        case let .strings(strings):
            var mapped: Set<HarpString> = []

            for string in strings {
                guard let newString = transform(string)
                else { return nil }

                mapped.insert(newString)
            }

            return .strings(mapped)
        }
    }

    // MARK: Private Type Properties

    private static let allText = "all"
    private static let bassText = "bass"
    private static let rangeSeparator = "–"

    // MARK: Private Type Methods

    //
    // The two sides of a range: split at an en dash, or at a hyphen that follows an octave number
    // (a hyphen before a digit is the minus sign of octave −1).
    //
    private static func _rangeBounds(_ text: String) -> (String, String)? {
        let characters = Array(text)

        for (index, character) in characters.enumerated() {
            let isSeparator = switch character {
            case "–":
                true

            case "-":
                characters[..<index].last { !$0.isWhitespace }?.isNumber ?? false

            default:
                false
            }

            if isSeparator {
                return (_trimmed(characters[..<index]),
                        _trimmed(characters[(index + 1)...]))
            }
        }

        return nil
    }

    private static func _string(_ token: String) throws(ParseError) -> HarpString {
        if let string = HarpString(plain: token) {
            return string
        }

        if Pitch(plain: token) != nil {
            throw .accidental(token)
        }

        throw .unknownToken(token)
    }

    private static func _trimmed(_ characters: some BidirectionalCollection<Character>) -> String {
        String(characters.drop { $0.isWhitespace }.reversed().drop { $0.isWhitespace }.reversed())
    }
}

// MARK: - Codable

extension HarpMuffle: Codable {

    // MARK: Public Initializers

    /// Creates a muffle by decoding its text form from the provided decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data isn’t a muffle’s text form.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)

        do {
            self = try Self(parsing: text)
        } catch {
            throw DecodingError.dataCorruptedError(in: container,
                                                   debugDescription: "Invalid harp muffle: \(text)")
        }
    }

    // MARK: Public Instance Methods

    /// Encodes this muffle’s text form into the provided encoder.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()

        try container.encode(description)
    }
}

// MARK: - CustomStringConvertible

extension HarpMuffle: CustomStringConvertible {

    // MARK: Public Instance Properties

    /// The muffle’s text form: `all`, `bass`, a range such as `C2–G2`, or strings from the lowest
    /// up, such as `D3 A3`.
    public var description: String {
        switch self {
        case .all:
            Self.allText

        case .bassWire:
            Self.bassText

        case let .range(range):
            "\(range.lowerBound)\(Self.rangeSeparator)\(range.upperBound)"

        case let .strings(strings):
            strings.sorted().map(\.description).joined(separator: " ")
        }
    }
}

// MARK: - Equatable

extension HarpMuffle: Equatable {
}

// MARK: - Hashable

extension HarpMuffle: Hashable {
}

// MARK: - Sendable

extension HarpMuffle: Sendable {
}
