// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorTuning

extension Work {

    // MARK: Public Nested Types

    /// Something in a harp part its pedal settings can’t play, or can play only with difficulty
    /// (see ``Work/harpPedalIssues(partID:rules:)``).
    ///
    /// Issues are worked out from the work each time they’re asked for, never stored. Unlike a
    /// ``Problem``, an issue never stands in the way of playing or exporting the work: an error
    /// means a harpist can’t play the part as it stands, a warning that they’d find it hard.
    public struct HarpPedalIssue {

        // MARK: Public Instance Properties

        /// The harp pedal table entry the issue is about, if any: the change at fault, or, for an
        /// uncovered note, the entry in force when it sounds (`nil` before the first entry). For an
        /// unplayable muffle, it’s the harp muffle table’s entry instead.
        public let entryID: EntryID?

        /// The pedal changes that would cover an uncovered note, or `nil` if there are none.
        ///
        /// The changes are made from the setting in force at ``fixTime`` (all naturals before the
        /// first entry), so a new entry there, with that setting and these changes applied, plays
        /// every pitch the note sounds: its start and end pitches, and those of any notes its
        /// ornamentation adds. They may bring issues of their own, such as a change too soon after
        /// the last one. There are none when a pitch has a double accidental, when the note’s
        /// pitches need one letter’s pedal in two positions, when the setting at ``fixTime``
        /// already covers them all, when another note sounding from ``fixTime`` until the note
        /// needs a pedal the changes would move, when an entry after ``fixTime`` would leave
        /// part of the note uncovered anyway, or when they would have one foot move two pedals at
        /// once, even adjacent ones, there or at the next entry. Always `nil` for every other kind
        /// of issue.
        public let fix: HarpPedals.Changes?

        /// Where the entry that makes ``fix`` belongs, as written, or `nil` when there’s no fix.
        ///
        /// It’s the latest written attack or release of a note of the part, or time of an
        /// entry, at or before the earliest moment the note sounds and its written attack: the
        /// note’s own attack, unless it starts sounding sooner, as a grace note before the beat
        /// or a rolled chord does. With none, it’s the work’s start, whose entry also covers what
        /// sounds before it.
        public let fixTime: WorkTime?

        /// What the issue is.
        public let kind: Kind

        /// The note the issue is about, if any: the uncovered note, or the note whose string
        /// still rings at a change. A note that ornamentation renders as several (a
        /// trill’s partner notes, its grace notes) is reported as the written note.
        public let noteID: NoteID?

        /// Another spelling of an uncovered note that the setting in force already plays, or `nil`
        /// if there is none: F for E♯, when F’s pedal is natural.
        ///
        /// It names the same piano key, so in 12-TET the note sounds as it did, and no pedal has to
        /// move. There is none for a note that sounds more than one pitch, as one that glides or
        /// has grace notes or a trill does, nor when a note played with it needs that string.
        /// Always `nil` for every other kind of issue.
        public let respelling: Pitch?

        /// For a wire, gut or nylon string still ringing, the string: what a muffle at the change,
        /// or after the note, must damp to clear the issue (see `HarpMuffle`). `nil` for every
        /// other kind.
        public let ringingString: HarpString?

        /// The issue’s severity, which follows from its ``kind``.
        public let severity: Severity

        /// The ID of the strand that holds ``noteID``, if the issue is about a note.
        public let strandID: StrandID?

        /// Where the issue is, as written: an uncovered note’s attack, or the time of the entry
        /// at fault.
        public let time: WorkTime

        /// For a change too soon or a string still ringing, how soon the change came against the
        /// time recommended: after the same foot’s previous change (on the foot furthest short of
        /// it, when both are), or after the string sounded. `nil` for every
        /// other kind.
        public let timing: Timing?

        // MARK: Internal Initializers

        internal init(kind: Kind,
                      time: WorkTime,
                      entryID: EntryID? = nil,
                      noteID: NoteID? = nil,
                      strandID: StrandID? = nil,
                      fix: HarpPedals.Changes? = nil,
                      fixTime: WorkTime? = nil,
                      respelling: Pitch? = nil,
                      timing: Timing? = nil,
                      ringingString: HarpString? = nil) {
            self.entryID = entryID
            self.fix = fix
            self.fixTime = fixTime
            self.kind = kind
            self.noteID = noteID
            self.respelling = respelling
            self.ringingString = ringingString
            self.severity = kind.severity
            self.strandID = strandID
            self.time = time
            self.timing = timing
        }
    }
}

// MARK: - Hashable

extension Work.HarpPedalIssue: Hashable {
}

// MARK: - Sendable

extension Work.HarpPedalIssue: Sendable {
}
