// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument

extension Work {

    // MARK: Public Nested Types

    /// Something in a part its instrument can’t play, or that its players can’t be expected to
    /// play (see ``Work/playabilityIssues(context:)``).
    ///
    /// Issues are worked out from the work each time they’re asked for, never stored. Like a
    /// ``HarpPedalIssue``, and unlike a ``Problem``, an issue never stands in the way of playing
    /// or exporting the work.
    public struct PlayabilityIssue {

        // MARK: Public Instance Properties

        /// The instrument definition the note or pedal entry was checked against: the one in
        /// force at its written time. `nil` for an issue that isn’t about either.
        public let instrumentID: InstrumentID?

        /// What the issue is.
        public let kind: Kind

        /// The note the issue is about, if any. A note that ornamentation renders as several (a
        /// trill’s partner notes, its grace notes) is reported as the written note.
        public let noteID: NoteID?

        /// The ID of the part the issue is in.
        public let partID: PartID

        /// The issue’s severity, which follows from its ``kind``.
        public let severity: Severity

        /// For a range issue, whether the note goes above or below the range. `nil` for every
        /// other kind.
        public let side: Side?

        /// The ID of the strand that holds ``noteID``, if the issue is about a note.
        public let strandID: StrandID?

        /// Where the issue is, as written: a note’s attack, the time of the pedal entry, or the
        /// time of the part’s first harp pedal or muffle entry.
        public let time: WorkTime

        // MARK: Internal Initializers

        internal init(kind: Kind,
                      partID: PartID,
                      time: WorkTime,
                      strandID: StrandID? = nil,
                      noteID: NoteID? = nil,
                      instrumentID: InstrumentID? = nil,
                      side: Side? = nil) {
            self.instrumentID = instrumentID
            self.kind = kind
            self.noteID = noteID
            self.partID = partID
            self.severity = kind.severity
            self.side = side
            self.strandID = strandID
            self.time = time
        }
    }
}

// MARK: - Hashable

extension Work.PlayabilityIssue: Hashable {
}

// MARK: - Sendable

extension Work.PlayabilityIssue: Sendable {
}
