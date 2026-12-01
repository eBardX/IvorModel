// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiTools

extension HarpMuffle {

    // MARK: Public Nested Types

    /// An error thrown when a muffle can’t be parsed (see ``HarpMuffle/init(parsing:)``).
    public enum ParseError {
        /// A string given with an accidental, such as `D♭3`: a muffle names strings, and a string
        /// has no accidental of its own.
        case accidental(String)

        /// Text with nothing in it.
        case empty

        /// A token that isn’t a string, or a range that isn’t two strings.
        case unknownToken(String)
    }
}

// MARK: - EnhancedError

extension HarpMuffle.ParseError: EnhancedError {

    // MARK: Public Instance Properties

    /// The error category for this error.
    public var category: Category? {
        Category("IvorModel")
    }

    /// The human-readable message for this error.
    public var message: String {
        switch self {
        case let .accidental(token):
            "A harp string has no accidental: \(token)"

        case .empty:
            "No harp muffle given"

        case let .unknownToken(token):
            "Unknown harp string: \(token)"
        }
    }
}

// MARK: - Equatable

extension HarpMuffle.ParseError: Equatable {
}

// MARK: - Sendable

extension HarpMuffle.ParseError: Sendable {
}
