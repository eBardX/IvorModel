// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning
public import XestiTools

extension HarpPedals {

    // MARK: Public Nested Types

    /// An error thrown when harp pedal changes can’t be parsed (see
    /// ``HarpPedals/Changes/init(parsing:)``).
    public enum ParseError {
        /// The same letter given twice with different positions, such as `D♭ D♯`.
        case conflictingPositions(Pitch.Letter)

        /// Text with no changes in it.
        case empty

        /// A token that isn’t a letter with an optional flat, natural or sharp sign.
        case unknownToken(String)
    }
}

// MARK: - EnhancedError

extension HarpPedals.ParseError: EnhancedError {

    // MARK: Public Instance Properties

    /// The error category for this error.
    public var category: Category? {
        Category("IvorModel")
    }

    /// The human-readable message for this error.
    public var message: String {
        switch self {
        case let .conflictingPositions(letter):
            "Conflicting harp pedal positions for \(letter)"

        case .empty:
            "No harp pedal changes given"

        case let .unknownToken(token):
            "Unknown harp pedal change: \(token)"
        }
    }
}

// MARK: - Equatable

extension HarpPedals.ParseError: Equatable {
}

// MARK: - Sendable

extension HarpPedals.ParseError: Sendable {
}
