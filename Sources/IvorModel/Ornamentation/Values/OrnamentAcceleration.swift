// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiNumbers

/// How much an ornament speeds up or slows down, as a rational number from `1/8` to `8`:
/// the rate it ends at, as a multiple of the rate it starts at.
///
/// An acceleration of `2` ends twice as fast as it starts, and one of `1/2` half as fast; `1` is
/// steady. It’s a multiple rather than a rate, so it means the same whatever the ornament’s own
/// rate and wherever that comes from.
public struct OrnamentAcceleration {

    // MARK: Public Initializers

    /// Creates an acceleration by decoding a number, throwing a `DecodingError` if it is out
    /// of range.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted.
    public init(from decoder: any Decoder) throws {
        try self.init(validatingFrom: decoder)
    }

    /// Creates an acceleration from a number value, returning `nil` if the value is out of
    /// range.
    ///
    /// - Parameter numberValue:    A rational number from `1/8` to `8`.
    public init?(numberValue: Number) {
        guard Self.isValid(numberValue)
        else { return nil }

        self.numberValue = numberValue
    }

    // MARK: Public Instance Properties

    /// The numeric value of this acceleration, from `1/8` to `8`.
    public let numberValue: Number
}

// MARK: -

extension OrnamentAcceleration {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether the given number is a valid acceleration.
    ///
    /// - Parameter numberValue:    The number to validate.
    ///
    /// - Returns:  `true` if `numberValue` is rational and from `1/8` to `8`; otherwise, `false`.
    public static func isValid(_ numberValue: Number) -> Bool {
        numberValue.isRational && numberValue * 8 >= 1 && numberValue <= 8
    }
}

// MARK: - NumberRepresentable

extension OrnamentAcceleration: NumberRepresentable {
}
