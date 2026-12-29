// © 2026 John Gary Pusey (see LICENSE.md)

extension Work.HarpPedalIssue {

    // MARK: Public Nested Types

    /// What a ``Work/HarpPedalIssue`` is.
    ///
    /// Only an uncovered note, a combination of pedals no harpist can move at once and a muffle no
    /// hand can reach are errors. Every timing finding is a warning: the timing rules are
    /// guidelines, and players differ.
    public enum Kind {

        /// Two adjacent pedals on one foot change at one entry (D–C or C–B on the left; E–F, F–G
        /// or G–A on the right). A warning: feasible, but hard and unreliable, and impossible for
        /// small feet. ``Work/pedalHarpPart(_:from:rules:addingMuffles:allowingRespelling:)`` never
        /// makes one, and no ``Work/HarpPedalIssue/fix`` does.
        case adjacentPedalsOnOneFoot

        /// An entry changes a foot’s pedals too soon after that foot’s previous change: under
        /// `HarpPedalRules.changeTime`, or under `HarpPedalRules.samePedalTime` when both
        /// changes move only the same pedal. The feet work independently, so a change on one
        /// foot puts no limit on the other’s. Measured in seconds, through the tempo map in a
        /// score-time work, after fermata holds. A warning.
        case changeTooSoon

        /// An entry moves a pedal whose letter sounded on a gut or nylon string (any above
        /// `HarpPedalRules.wireStringTop`) under its `HarpPedalRules.ringTime(of:)` before, so the
        /// moving disc bends the ringing string’s pitch. One issue for each such string. Not
        /// reported when the first notes at or after the change replay that string, or a muffle
        /// damps it in between. A warning, and a milder one than
        /// ``wireStringRinging``: these strings ring for less time, and a muffle after the
        /// note clears it.
        case gutStringRinging

        /// Two pedals on one foot that aren’t adjacent change at one entry (D with B, or E with
        /// G or A, or F with A). An error: one foot can’t move them together.
        case nonAdjacentPedalsOnOneFoot

        /// Three or more pedals change at one entry. An error: two feet can move two pedals at
        /// once, at most.
        case tooManyPedals

        /// A note isn’t covered by the setting in force when it sounds: its start or end pitch’s
        /// accidental doesn’t match its letter’s pedal, or no setting is in force yet. Every
        /// pitch rendering plays is checked, at the time it plays: grace notes, an ornament’s
        /// partner notes, a gliding note’s end pitch. An entry at the work’s start also covers
        /// the grace notes or rolled tones that sound before it. An error.
        case uncoveredNote

        /// A muffle names strings one hand can’t damp at once, by itself or together with the
        /// others named at the same time (see `HarpMuffle.isPlayable`). An error. It still counts
        /// as damping them, in the other checks and in playback.
        case unplayableMuffle

        /// An entry moves a pedal whose letter sounded on a bass wire string (at or below
        /// `HarpPedalRules.wireStringTop`) under `HarpPedalRules.wireRingTime` before, so
        /// the moving disc may buzz against the ringing string. Not reported when the first notes
        /// at or after the change replay that string, or a muffle damps it in between. A warning.
        case wireStringRinging
    }
}

// MARK: -

extension Work.HarpPedalIssue.Kind {

    // MARK: Internal Instance Properties

    internal var severity: Work.HarpPedalIssue.Severity {
        switch self {
        case .adjacentPedalsOnOneFoot,
             .changeTooSoon,
             .gutStringRinging,
             .wireStringRinging:
            .warning

        case .nonAdjacentPedalsOnOneFoot,
             .tooManyPedals,
             .uncoveredNote,
             .unplayableMuffle:
            .error
        }
    }
}

// MARK: - Hashable

extension Work.HarpPedalIssue.Kind: Hashable {
}

// MARK: - Sendable

extension Work.HarpPedalIssue.Kind: Sendable {
}
