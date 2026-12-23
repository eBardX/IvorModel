// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

extension Template {

    // MARK: Public Nested Types

    /// The analysis data of a template — its ``Template/Model`` — at the template’s pitch notation and
    /// time basis.
    public enum Content {
        /// Score-time analysis data using absolute (frequency) pitch notation.
        case absoluteScore(Model<ScoreTime, Frequency>)

        /// Wall-time analysis data using absolute (frequency) pitch notation.
        case absoluteWall(Model<WallTime, Frequency>)

        /// Score-time analysis data using keyboard (MIDI note number) pitch notation.
        case keyboardScore(Model<ScoreTime, NoteNumber>)

        /// Wall-time analysis data using keyboard (MIDI note number) pitch notation.
        case keyboardWall(Model<WallTime, NoteNumber>)

        /// Score-time analysis data using standard (staff) pitch notation.
        case standardScore(Model<ScoreTime, Pitch>)

        /// Wall-time analysis data using standard (staff) pitch notation.
        case standardWall(Model<WallTime, Pitch>)
    }
}

// MARK: -

extension Template.Content {

    // MARK: Internal Instance Properties

    internal var pitchNotation: PitchNotation {
        switch self {
        case .absoluteScore,
             .absoluteWall:
            .absolute

        case .keyboardScore,
             .keyboardWall:
            .keyboard

        case .standardScore,
             .standardWall:
            .standard
        }
    }

    internal var timeBasis: TimeBasis {
        switch self {
        case .absoluteScore,
             .keyboardScore,
             .standardScore:
            .score

        case .absoluteWall,
             .keyboardWall,
             .standardWall:
            .wall
        }
    }
}

// MARK: - Codable

extension Template.Content: Codable {

    // MARK: Public Initializers

    /// Creates a template content value by decoding from the provided decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let pitchNotation = try container.decode(PitchNotation.self,
                                                 forKey: .pitchNotation)

        let timeBasis = try container.decode(TimeBasis.self,
                                             forKey: .timeBasis)

        switch (pitchNotation, timeBasis) {
        case (.absolute, .score):
            self = try .absoluteScore(container.decode(Template.Model<ScoreTime, Frequency>.self,
                                                       forKey: .model))

        case (.absolute, .wall):
            self = try .absoluteWall(container.decode(Template.Model<WallTime, Frequency>.self,
                                                      forKey: .model))

        case (.keyboard, .score):
            self = try .keyboardScore(container.decode(Template.Model<ScoreTime, NoteNumber>.self,
                                                       forKey: .model))

        case (.keyboard, .wall):
            self = try .keyboardWall(container.decode(Template.Model<WallTime, NoteNumber>.self,
                                                      forKey: .model))

        case (.standard, .score):
            self = try .standardScore(container.decode(Template.Model<ScoreTime, Pitch>.self,
                                                       forKey: .model))

        case (.standard, .wall):
            self = try .standardWall(container.decode(Template.Model<WallTime, Pitch>.self,
                                                      forKey: .model))
        }
    }

    // MARK: Public Instance Methods

    /// Encodes this template content into the provided encoder.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        //
        // Maintain order:
        //
        try container.encode(pitchNotation,
                             forKey: .pitchNotation)

        try container.encode(timeBasis,
                             forKey: .timeBasis)

        switch self {
        case let .absoluteScore(model):
            try container.encode(model,
                                 forKey: .model)

        case let .absoluteWall(model):
            try container.encode(model,
                                 forKey: .model)

        case let .keyboardScore(model):
            try container.encode(model,
                                 forKey: .model)

        case let .keyboardWall(model):
            try container.encode(model,
                                 forKey: .model)

        case let .standardScore(model):
            try container.encode(model,
                                 forKey: .model)

        case let .standardWall(model):
            try container.encode(model,
                                 forKey: .model)
        }
    }

    // MARK: Private Nested Types

    private enum CodingKeys: String, CodingKey {
        case model
        case pitchNotation
        case timeBasis
    }
}

// MARK: - Sendable

extension Template.Content: Sendable {
}
