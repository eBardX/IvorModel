// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Internal Nested Types

    //
    // A score-time work's content once its fermatas and caesuras are turned into time, and where each
    // fermata's span now starts.
    //
    internal struct ScoreTimeline<PitchType: PitchProtocol> {

        // MARK: Internal Instance Properties

        internal let keyTable: KeyTable<ScoreTime>
        internal let meterTable: MeterTable
        internal let parts: [Part<ScoreTime, PitchType>]
        internal let tempoMap: TempoMap
        internal let times: [Number]
    }
}
