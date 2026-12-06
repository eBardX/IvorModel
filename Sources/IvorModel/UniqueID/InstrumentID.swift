// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

/// A unique ID for an instrument definition held by a ``Work``, represented as a validated
/// string.
///
/// Persisted with the work. Instrument tables and realizations refer to definitions by this
/// ID. An instrument’s ID is unique within its ``Work``; a duplicated work’s instruments keep
/// theirs, so the same ID may appear in more than one work.
public struct InstrumentID {

    // MARK: Public Initializers

    /// Creates an instrument ID from a string value already known to be valid.
    ///
    /// - Parameter stringValue:    The string identifying the instrument definition.
    public init(uncheckedStringValue stringValue: String) {
        self.stringValue = stringValue
    }

    // MARK: Public Instance Properties

    /// The string value of this instrument ID.
    public let stringValue: String
}

// MARK: - UniqueID

extension InstrumentID: UniqueID {

    // MARK: Public Type Properties

    public nonisolated(unsafe) static let validPattern = /I\$[0-9A-Za-z]{22}/

    public static let validPrefix = "I$"
}
