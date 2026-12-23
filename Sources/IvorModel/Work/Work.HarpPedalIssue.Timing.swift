// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

extension Work.HarpPedalIssue {

    // MARK: Public Nested Types

    /// How soon a change came, against the time the rules recommend: after the same foot’s previous
    /// change (``Work/HarpPedalIssue/Kind/changeTooSoon``), or after a string of a pedal it moves
    /// sounded (``Work/HarpPedalIssue/Kind/wireStringRinging``,
    /// ``Work/HarpPedalIssue/Kind/gutStringRinging``).
    ///
    /// Both are in seconds as the work sounds: through the tempo map in a score-time work, after fermata
    /// holds. Together they say how seriously to take the warning: a change a little short of the
    /// recommended time is a small ask; one far short of it may not be playable.
    public struct Timing {

        // MARK: Public Instance Properties

        /// The time since the same foot’s previous change, or since the string sounded.
        public let elapsed: WallDuration

        /// The time the rules recommend: `HarpPedalRules.changeTime`, or
        /// `HarpPedalRules.samePedalTime` when both changes move only the same pedal; for a wire
        /// string, `HarpPedalRules.wireRingTime`; for a gut or nylon string,
        /// `HarpPedalRules.gutRingTime`.
        public let recommended: WallDuration

        // MARK: Internal Initializers

        internal init(elapsed: WallDuration,
                      recommended: WallDuration) {
            self.elapsed = elapsed
            self.recommended = recommended
        }
    }
}

// MARK: - Hashable

extension Work.HarpPedalIssue.Timing: Hashable {
}

// MARK: - Sendable

extension Work.HarpPedalIssue.Timing: Sendable {
}
