// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

extension Work {

    // MARK: Public Nested Types

    /// The body of score-time content, whatever its pitch notation: its parts and key table, and the
    /// tempo map and meter table that only score time has.
    ///
    /// ``Work/ScoreBody`` is the one conforming type. Code for every score-time work casts a
    /// content’s body to `any Work.ScoreTimeBody` and opens that, so it is written once for all
    /// three pitch notations; a failed cast means wall-time content.
    public protocol ScoreTimeBody: Body where TimeType == ScoreTime {

        // MARK: Public Instance Properties

        /// The body’s meter table.
        var meterTable: MeterTable { get set }

        /// The body’s tempo map.
        var tempoMap: TempoMap { get set }
    }
}

// MARK: -

extension Work.ScoreTimeBody {

    // MARK: Public Instance Properties

    /// The score-time range spanned by the notes of the body’s parts, or `nil` if there are none.
    public var scoreTimeRange: ClosedRange<ScoreTime>? {
        Work.aggregateTimeRange(of: parts)
    }
}
