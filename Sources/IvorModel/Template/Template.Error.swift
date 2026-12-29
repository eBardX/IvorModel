// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import XestiTools

extension Template {

    // MARK: Public Nested Types

    /// An error thrown by ``Template`` operations.
    public enum Error {
        /// The generation options don’t match the template’s pitch notation and time basis, the
        /// analysis options don’t match the work’s, or the template has no such chain, or none
        /// with states of those types, to remove states from.
        case incompatibleOptions

        /// Templates mixed or used side by side in generation differ in pitch notation or time
        /// basis, or can’t generate with the recipe’s orders and chains; or templates mixed differ
        /// in state recipe.
        case incompatibleTemplates

        /// The generation contrast is not positive and finite.
        case invalidContrast

        /// The generation length, or a cadence’s minimum length, is not positive.
        case invalidLimit

        /// The maximum pattern depth is not a positive integer.
        case invalidMaximumOrder

        /// The generation mixing has a blend weight outside 0 to 1 (exclusive), a morph length
        /// that is not positive, or an invalid morph curve.
        case invalidMixing

        /// The requested pattern depth exceeds the maximum supported depth.
        case invalidOrder(Int)

        /// The phrase to continue has no note events.
        case invalidPhrase

        /// The pruning’s minimum count is less than 2, or its lowest order less than 1.
        case invalidPruning

        /// The state recipe records neither pitch nor duration, or separates pitch and duration
        /// without recording both.
        case invalidStateRecipe

        /// An analysis tolerance is not positive and finite, or a quantization grid has no
        /// factors or a factor that is not positive.
        case invalidTolerance

        /// An analysis variant has a time factor that isn’t rational, positive and other than 1, or
        /// a unison transposition, or appears twice.
        case invalidVariants

        /// A note that the source scope names isn’t in the work.
        case noteNotFound(NoteID)

        /// Parts generated side by side can’t share a recipe that limits the number of notes,
        /// limits or chooses pitches, continues a phrase, ends on a cadence, or mixes in templates.
        case optionsNotShareable

        /// A part that the source scope names isn’t in the work, or the part to start from isn’t
        /// one that the scope reaches into.
        case partNotFound(PartID)

        /// The source scope names nothing, or several parts without a note among them.
        case sourceIsEmpty

        /// A strand that the source scope names isn’t in the work.
        case strandNotFound(StrandID)

        /// The template is locked, so it cannot be modified.
        case templateIsLocked

        /// A template that a generation recipe mixes in, or that a strand was generated from,
        /// wasn’t supplied.
        case templateNotFound(TemplateID)

        /// The template was encoded with an unsupported version number.
        case unsupportedVersion(Int)
    }
}

// MARK: - EnhancedError

extension Template.Error: EnhancedError {

    // MARK: Public Instance Properties

    /// The error category for this error.
    public var category: Category? {
        Category("IvorModel")
    }

    /// The human-readable message for this error.
    public var message: String {
        switch self {
        case .incompatibleOptions:
            "Options must match the pitch notation and time basis"

        case .incompatibleTemplates:
            "Templates used together must share pitch notation and time basis, support the order and, if mixed, learn the same things"

        case .invalidContrast:
            "Contrast must be positive (> 0)"

        case .invalidLimit:
            "Limit must be positive (> 0)"

        case .invalidMaximumOrder:
            "Maximum order must be positive (> 0)"

        case .invalidMixing:
            "Blend weight must be between 0 and 1 (exclusive), and morph length must be positive"

        case let .invalidOrder(maxOrder):
            "Order must be between 0 and \(maxOrder) (inclusive)"

        case .invalidPhrase:
            "A phrase to continue must have at least one note or rest"

        case .invalidPruning:
            "Pruning must keep transitions seen a minimum of 2 or more times, at orders from 1 or higher"

        case .invalidStateRecipe:
            "A template must learn pitches, durations or both; to learn them separately, it must learn both"

        case .invalidTolerance:
            "Tolerance must be positive (> 0)"

        case .invalidVariants:
            "Variants must have rational, positive time factors other than 1, transpositions other than a unison, and no duplicates"

        case let .noteNotFound(noteID):
            "No note in the work has ID \(noteID.stringValue)"

        case .optionsNotShareable:
            "Parts generated together can’t share a number of notes, pitch limits, a start pitch, a phrase, a cadence or a template mix"

        case let .partNotFound(partID):
            "No part in the work has ID \(partID.stringValue)"

        case .sourceIsEmpty:
            "A template source must name a part, strands or notes"

        case let .strandNotFound(strandID):
            "No strand in the work has ID \(strandID.stringValue)"

        case .templateIsLocked:
            "The template is locked and cannot be modified."

        case let .templateNotFound(templateID):
            "Template \(templateID) wasn’t found"

        case let .unsupportedVersion(version):
            "Unsupported Ivor template version: \(version)"
        }
    }
}

// MARK: - Equatable

extension Template.Error: Equatable {
}

// MARK: - Sendable

extension Template.Error: Sendable {
}
