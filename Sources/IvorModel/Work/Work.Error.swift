// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorTiming
public import IvorTuning
public import XestiTools

extension Work {

    // MARK: Public Nested Types

    /// An error thrown by ``Work`` operations.
    public enum Error {
        /// The work’s default instrument can’t be removed or replaced.
        case defaultInstrumentNotRemovable(InstrumentID)

        /// Two notes share a note ID. Within a work, every note has an identity of its own.
        case duplicateNoteID(NoteID)

        /// Two parts share a part ID.
        case duplicatePartID(PartID)

        /// Two realizations share a realization ID.
        case duplicateRealizationID(RealizationID)

        /// Two strands share a strand ID. Within a work, every strand has an identity of its own.
        case duplicateStrandID(StrandID)

        /// A failure that occurred in a part’s dynamic map, or in a strand’s own, while
        /// carrying it along with a transform.
        case dynamicMapTransformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// The quantization factors array is empty.
        case emptyQuantizationFactors

        /// A failure that occurred in a part’s harp muffle table while carrying it along with a
        /// transform.
        case harpMuffleTableTransformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// A failure that occurred in a part’s harp pedal table while carrying it along with a
        /// transform.
        case harpPedalTableTransformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// An instrument definition can’t be removed while an instrument table refers to it.
        case instrumentInUse(InstrumentID)

        /// A failure that occurred in a part’s instrument table, or in a strand’s own, while
        /// carrying it along with a transform.
        case instrumentTableTransformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// The conversion context’s keyboard layout is invalid for the conversion or for the
        /// context’s tuning system.
        case invalidKeyboardLayout(KeyboardLayout.Problem)

        /// A quantization factor that is not a positive integer.
        case invalidQuantizationFactor(Int)

        /// A failure that occurred in the work’s key table while carrying it along with
        /// a whole-work transform.
        case keyTableTransformFailure(kind: TransformKind, detail: String)

        /// A part’s last strand can’t be removed or extracted: a part always has a strand.
        case lastStrand(StrandID)

        /// A failure that occurred in a part’s mark table while carrying it along with a
        /// transform.
        case markTableTransformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// A failure that occurred in the work’s meter table while carrying it along with a
        /// whole-work transform.
        case meterTableTransformFailure(kind: TransformKind, detail: String)

        /// The conversion context is missing a keyboard layout.
        case missingKeyboardLayout

        /// The conversion context is missing a pitch standard.
        case missingPitchStandard

        /// The conversion context is missing a tuning system.
        case missingTuningSystem

        /// A work must have at least one realization.
        case noRealizations

        /// A failure that occurred in a part’s pan map while carrying it along with a transform.
        case panMapTransformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// A part has no strands. Every part has at least one.
        case partHasNoStrands(PartID)

        /// A failure that occurred in one of a part’s pedal tables while carrying it along with a
        /// transform.
        case pedalTableTransformFailure(kind: TransformKind, partID: PartID, pedal: Pedal, detail: String)

        /// The requested operation requires a pitch notation that the work, or the work or template
        /// being copied or generated from, does not use.
        case pitchNotationMismatch(expected: PitchNotation)

        /// A strand operation’s scope names notes outside the strand it works on.
        case scopeOutsideStrand(StrandID)

        /// The strand wasn’t generated from a template, so it can’t be generated again.
        case strandNotGenerated(StrandID)

        /// The strands must all be in one part.
        case strandsInDifferentParts

        /// A failure that occurred in the work’s tempo map while carrying it along with a
        /// whole-work transform.
        case tempoMapTransformFailure(kind: TransformKind, detail: String)

        /// The requested operation requires a time basis that the work, the work or template being
        /// copied or generated from, or the time to start at, does not use.
        case timeBasisMismatch(expected: TimeBasis)

        /// A failure that occurred in the note table of one of a part’s strands while applying a
        /// transform.
        case transformFailure(kind: TransformKind, partID: PartID, detail: String)

        /// A note in the part has a pitch with no counterpart in the target pitch notation.
        case unconvertiblePitch(partID: PartID)

        /// No instrument definition in the work has the given ID.
        case unknownInstrumentID(InstrumentID)

        /// No note in the work has the given ID.
        case unknownNoteID(NoteID)

        /// No part in the work has the given ID.
        case unknownPartID(PartID)

        /// No strand in the work has the given ID.
        case unknownStrandID(StrandID)

        /// Converting pitches between the two notations is not supported.
        case unsupportedPitchConversion(from: PitchNotation, to: PitchNotation)

        /// The context’s tuning system does not support standard pitch notation.
        case unsupportedStandardConversion

        /// The work was encoded with an unsupported version number.
        case unsupportedVersion(Int)

        /// The work is locked, so its content cannot be modified.
        case workIsLocked
    }
}

// MARK: - EnhancedError

extension Work.Error: EnhancedError {

    // MARK: Public Instance Properties

    /// The error category for this error.
    public var category: Category? {
        Category("IvorModel")
    }

    /// The human-readable message for this error.
    public var message: String {
        switch self {
        case let .defaultInstrumentNotRemovable(instrumentID):
            "Instrument \(instrumentID.stringValue) is the work’s default instrument."

        case let .duplicateNoteID(noteID):
            "Duplicate note ID: \(noteID.stringValue)"

        case let .duplicatePartID(partID):
            "Duplicate part ID: \(partID.stringValue)"

        case let .duplicateRealizationID(realizationID):
            "Duplicate realization ID: \(realizationID.stringValue)"

        case let .duplicateStrandID(strandID):
            "Duplicate strand ID: \(strandID.stringValue)"

        case let .dynamicMapTransformFailure(kind, partID, detail):
            "Dynamic map failure during \(kind) of part \(partID.stringValue): \(detail)"

        case .emptyQuantizationFactors:
            "Invalid quantization factors: empty"

        case let .harpMuffleTableTransformFailure(kind, partID, detail):
            "Harp muffle table failure during \(kind) of part \(partID.stringValue): \(detail)"

        case let .harpPedalTableTransformFailure(kind, partID, detail):
            "Harp pedal table failure during \(kind) of part \(partID.stringValue): \(detail)"

        case let .instrumentInUse(instrumentID):
            "Instrument \(instrumentID.stringValue) is in use."

        case let .instrumentTableTransformFailure(kind, partID, detail):
            "Instrument table failure during \(kind) of part \(partID.stringValue): \(detail)"

        case let .invalidKeyboardLayout(problem):
            TuningError.invalidKeyboardLayout(problem).message

        case let .invalidQuantizationFactor(factor):
            "Invalid quantization factor: \(factor)"

        case let .keyTableTransformFailure(kind, detail):
            "Key table failure during \(kind): \(detail)"

        case let .lastStrand(strandID):
            "Strand \(strandID.stringValue) is its part’s last strand."

        case let .markTableTransformFailure(kind, partID, detail):
            "Mark table failure during \(kind) of part \(partID.stringValue): \(detail)"

        case let .meterTableTransformFailure(kind, detail):
            "Meter table failure during \(kind): \(detail)"

        case .missingKeyboardLayout:
            "A keyboard layout is required for this conversion."

        case .missingPitchStandard:
            "A pitch standard is required for this conversion."

        case .missingTuningSystem:
            "A tuning system is required for this conversion."

        case .noRealizations:
            "A work must have at least one realization."

        case let .panMapTransformFailure(kind, partID, detail):
            "Pan map failure during \(kind) of part \(partID.stringValue): \(detail)"

        case let .partHasNoStrands(partID):
            "Part \(partID.stringValue) has no strands."

        case let .pedalTableTransformFailure(kind, partID, pedal, detail):
            "Pedal table failure (\(pedal.rawValue)) during \(kind) of part \(partID.stringValue): \(detail)"

        case let .pitchNotationMismatch(expected):
            "This transform requires \(expected) pitch notation."

        case let .scopeOutsideStrand(strandID):
            "The scope names notes outside strand \(strandID.stringValue)."

        case let .strandNotGenerated(strandID):
            "Strand \(strandID.stringValue) wasn’t generated from a template."

        case .strandsInDifferentParts:
            "The strands must all be in one part."

        case let .tempoMapTransformFailure(kind, detail):
            "Tempo map failure during \(kind): \(detail)"

        case let .timeBasisMismatch(expected):
            "This transform requires \(expected) time basis."

        case let .transformFailure(kind, partID, detail):
            "Note table failure during \(kind) of part \(partID.stringValue): \(detail)"

        case let .unconvertiblePitch(partID):
            "Part \(partID.stringValue) has a pitch with no counterpart in the target pitch notation."

        case let .unknownInstrumentID(instrumentID):
            "No instrument in the work has ID \(instrumentID.stringValue)."

        case let .unknownNoteID(noteID):
            "No note in the work has ID \(noteID.stringValue)."

        case let .unknownPartID(partID):
            "No part in the work has ID \(partID.stringValue)."

        case let .unknownStrandID(strandID):
            "No strand in the work has ID \(strandID.stringValue)."

        case let .unsupportedPitchConversion(from, to):
            "Conversion from \(from) pitch notation to \(to) pitch notation is not supported."

        case .unsupportedStandardConversion:
            "The tuning system does not support standard pitch notation."

        case let .unsupportedVersion(version):
            "Unsupported Ivor work version: \(version)"

        case .workIsLocked:
            "The work is locked and cannot be modified."
        }
    }
}

// MARK: - Equatable

extension Work.Error: Equatable {
}

// MARK: - Sendable

extension Work.Error: Sendable {
}
