// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

extension Work.Content {

    // MARK: Public Nested Types

    /// A work’s content as one of six cases, one for each pitch notation and time basis, read
    /// through ``Work/Content/cases``.
    ///
    /// For code that handles each kind of content in its own way and wants the compiler to check
    /// that it handles them all. Code that works the same way for every kind is written once,
    /// over ``Work/Content/body``, instead.
    public enum Cases {
        /// Score-time parts using absolute (frequency) pitch notation, with an associated tempo
        /// map, meter table and key table.
        case absoluteScore([Part<ScoreTime, Frequency>], TempoMap, MeterTable, KeyTable<ScoreTime>)

        /// Wall-time parts using absolute (frequency) pitch notation, with an associated key table.
        case absoluteWall([Part<WallTime, Frequency>], KeyTable<WallTime>)

        /// Score-time parts using keyboard (MIDI note number) pitch notation, with an associated
        /// tempo map, meter table and key table.
        case keyboardScore([Part<ScoreTime, NoteNumber>], TempoMap, MeterTable, KeyTable<ScoreTime>)

        /// Wall-time parts using keyboard (MIDI note number) pitch notation, with an associated key
        /// table.
        case keyboardWall([Part<WallTime, NoteNumber>], KeyTable<WallTime>)

        /// Score-time parts using standard (staff) pitch notation, with an associated tempo map,
        /// meter table and key table.
        case standardScore([Part<ScoreTime, Pitch>], TempoMap, MeterTable, KeyTable<ScoreTime>)

        /// Wall-time parts using standard (staff) pitch notation, with an associated key table.
        case standardWall([Part<WallTime, Pitch>], KeyTable<WallTime>)
    }
}

// MARK: - Sendable

extension Work.Content.Cases: Sendable {
}
