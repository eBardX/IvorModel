// © 2026 John Gary Pusey (see LICENSE.md)

extension ArpeggioRules {

    // MARK: Public Nested Types

    /// How a pedal harp’s chords with no arpeggio sign are played.
    ///
    /// Harpists seldom play such a chord flat: they roll it lightly, very fast. How much depends
    /// on the style, so a work or part can say; a bracket keeps one chord flat (see
    /// ``Extra/nonArpeggio``). Only ``RenderingOptions/rollsHarpChords`` puts it
    /// to use; the score itself never gains a sign.
    public enum HarpChords {

        /// Every tone starts together, as written.
        case flat

        /// The tones start one after another from the lowest up, the first on the beat, this far
        /// apart, or with `nil`, a small share of what a marked roll of the same chord has by
        /// default (see ``RenderingDefaults/lightRollShare``).
        case lightlyRolled(Spread?)
    }
}

// MARK: - Codable

extension ArpeggioRules.HarpChords: Codable {

    // MARK: Public Initializers

    /// Creates a harp chord rule by decoding its one case, `{"flat": true}`,
    /// `{"lightlyRolled": true}` or `{"lightlyRolled": spread}`.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CaseCodingKey.self)
        let key = try CaseCodingKey.caseKey(of: container, typeName: "ArpeggioRules.HarpChords")

        switch key.stringValue {
        case Self.flatKey:
            self = .flat

        case Self.lightlyRolledKey:
            if (try? container.decode(Bool.self, forKey: key)) == true {
                self = .lightlyRolled(nil)
            } else {
                self = try .lightlyRolled(container.decode(ArpeggioRules.Spread.self, forKey: key))
            }

        default:
            throw CaseCodingKey.unknownCase(key, in: container, typeName: "ArpeggioRules.HarpChords")
        }
    }

    // MARK: Public Instance Methods

    /// Encodes this harp chord rule as its one case, `{"flat": true}`, `{"lightlyRolled": true}`
    /// or `{"lightlyRolled": spread}`.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CaseCodingKey.self)

        switch self {
        case .flat:
            try container.encode(true, forKey: CaseCodingKey(Self.flatKey))

        case .lightlyRolled(nil):
            try container.encode(true, forKey: CaseCodingKey(Self.lightlyRolledKey))

        case let .lightlyRolled(spread?):
            try container.encode(spread, forKey: CaseCodingKey(Self.lightlyRolledKey))
        }
    }

    // MARK: Private Type Properties

    private static var flatKey: String {
        "flat"
    }

    private static var lightlyRolledKey: String {
        "lightlyRolled"
    }
}

// MARK: - Hashable

extension ArpeggioRules.HarpChords: Hashable {
}

// MARK: - Sendable

extension ArpeggioRules.HarpChords: Sendable {
}
