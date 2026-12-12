// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument

extension Work.PlayabilityIssue {

    // MARK: Public Nested Types

    /// What a ``Work/PlayabilityIssue`` is.
    public enum Kind {

        /// A part has harp pedal or muffle entries, but never plays a pedal harp (an instrument
        /// whose profile says it is one, `Instrument.Profile.isPedalHarp`). A notice: the entries
        /// still play and export, but likely belong to another part, or the part’s instrument
        /// needs changing.
        case harpDataWithoutPedalHarp

        /// A note sounds a pitch outside its instrument’s possible range: what the instrument
        /// can play at all. An error.
        case outsidePossibleRange

        /// A note sounds a pitch inside its instrument’s possible range but outside the range of
        /// the given grade, the part’s target grade (see ``Work/targetGrade(for:)``). A warning.
        case outsideTargetRange(Instrument.TargetGrade)

        /// A part has entries for the given pedal while it plays an instrument without that
        /// pedal (see `Instrument.Profile.pedals`). A notice: the entries still play and export,
        /// and may be meant for a synthesizer sound, but the instrument itself can’t follow them.
        case pedalNotOnInstrument(Pedal)
    }
}

// MARK: -

extension Work.PlayabilityIssue.Kind {

    // MARK: Internal Instance Properties

    internal var severity: Work.PlayabilityIssue.Severity {
        switch self {
        case .harpDataWithoutPedalHarp:
            .notice

        case .outsidePossibleRange:
            .error

        case .outsideTargetRange:
            .warning

        case .pedalNotOnInstrument:
            .notice
        }
    }
}

// MARK: - Hashable

extension Work.PlayabilityIssue.Kind: Hashable {
}

// MARK: - Sendable

extension Work.PlayabilityIssue.Kind: Sendable {
}
