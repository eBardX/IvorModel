// © 2026 John Gary Pusey (see LICENSE.md)

/// How many players a part is written for: a number of them, or a section of no given size.
///
/// It decides how many notes the part can sound at once (see
/// ``Work/playabilityIssues(context:)``): what its instrument can, times the number of players.
/// A section’s notes can always be divided among its players, so it has no limit.
public struct Players {

    // MARK: Public Initializers

    /// Creates a number of players, returning `nil` if the number is `0`.
    ///
    /// - Parameter count:  The number of players, at least `1`.
    public init?(count: UInt) {
        guard count >= 1
        else { return nil }

        self.count = count
    }

    // MARK: Public Instance Properties

    /// The number of players, at least `1`, or `nil` for a section.
    public let count: UInt?

    // MARK: Private Initializers

    private init(unchecked count: UInt?) {
        self.count = count
    }
}

// MARK: -

extension Players {

    // MARK: Public Type Properties

    /// One player.
    public static let one = Self(unchecked: 1)

    /// A section of no given size.
    public static let section = Self(unchecked: nil)

    // MARK: Private Type Properties

    private static let sectionName = "section"
}

// MARK: - Codable

extension Players: Codable {

    // MARK: Public Initializers

    /// Creates players by decoding from the provided decoder: a number, or `"section"`.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let name = try? container.decode(String.self) {
            guard name == Self.sectionName
            else { throw DecodingError.dataCorruptedError(in: container,
                                                          debugDescription: "Invalid players: \(name)") }

            self = .section

            return
        }

        let count = try container.decode(UInt.self)

        guard let players = Self(count: count)
        else { throw DecodingError.dataCorruptedError(in: container,
                                                      debugDescription: "Invalid number of players: \(count)") }

        self = players
    }

    // MARK: Public Instance Methods

    /// Encodes these players into the provided encoder: a number, or `"section"`.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()

        if let count {
            try container.encode(count)
        } else {
            try container.encode(Self.sectionName)
        }
    }
}

// MARK: - Hashable

extension Players: Hashable {
}

// MARK: - Sendable

extension Players: Sendable {
}
