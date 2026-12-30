// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import XestiTools

extension MeterTable {

    // MARK: Public Nested Types

    /// A snapshot of an entry in a ``MeterTable``.
    ///
    /// There is deliberately no public initializer. Values of this type come only from a
    /// ``MeterTable``, so the ``entryID`` of one identifies an entry in that table — until that
    /// entry is removed — and can be passed back to methods such as
    /// ``MeterTable/remove(entryID:)``.
    public struct Entry {

        // MARK: Public Instance Properties

        /// The beats set by hand for bars of the entry’s meter, as their lengths in whole notes, or
        /// `nil` if they follow from the meter.
        public let customPulse: [ScoreDuration]?

        /// The stable identity of the entry.
        public let entryID: EntryID

        /// The extra data attached to the entry, if any.
        public let extras: Extras?

        /// The meter in effect from the entry on.
        public let meter: Meter

        /// The score time at which the entry starts a new bar.
        public let scoreTime: ScoreTime

        // MARK: Internal Initializers

        internal init(_ entry: StoredEntry) {
            self.customPulse = entry.customPulse
            self.entryID = entry.entryID
            self.extras = entry.extras
            self.meter = entry.meter
            self.scoreTime = entry.scoreTime
        }
    }
}

// MARK: -

extension MeterTable.Entry {

    // MARK: Public Instance Properties

    /// The felt beats of one full bar from the entry on, as their lengths in whole notes: its
    /// ``customPulse``, or else its meter’s own. It’s empty for a free meter.
    public var pulse: [ScoreDuration] {
        customPulse ?? meter.pulse
    }
}

// MARK: - Equatable

extension MeterTable.Entry: Equatable {
}

// MARK: - Sendable

extension MeterTable.Entry: Sendable {
}
