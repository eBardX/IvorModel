// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiNumbers
public import XestiTools

extension KeyTable {

    // MARK: Public Nested Types

    /// An error thrown by ``KeyTable`` operations.
    public enum Error {
        /// An entry whose augmented time can’t be represented.
        case augmentFailure(TimeType)

        /// An entry whose diminished time can’t be represented.
        case diminishFailure(TimeType)

        /// An entry that would land on a time another entry already occupies.
        case entryExists(TimeType)

        /// An augmentation factor that is not a positive rational number ≥ 1.
        case invalidAugmentationFactor(Number)

        /// A diminution factor that is not a positive rational number ≥ 1.
        case invalidDiminutionFactor(Number)
    }
}

// MARK: - EnhancedError

extension KeyTable.Error: EnhancedError {

    // MARK: Public Instance Properties

    /// The error category for this error.
    public var category: Category? {
        Category("IvorModel")
    }

    /// The human-readable message for this error.
    public var message: String {
        switch self {
        case let .augmentFailure(time):
            "Unable to augment key table entry, time: \(time)"

        case let .diminishFailure(time):
            "Unable to diminish key table entry, time: \(time)"

        case let .entryExists(time):
            "Key table entry already exists, time: \(time)"

        case let .invalidAugmentationFactor(factor):
            "Invalid augmentation factor: \(factor)"

        case let .invalidDiminutionFactor(factor):
            "Invalid diminution factor: \(factor)"
        }
    }
}

// MARK: - Equatable

extension KeyTable.Error: Equatable {
}

// MARK: - Sendable

extension KeyTable.Error: Sendable {
}
