// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Internal Type Aliases

    //
    // The segments key detection reads, with their starts.
    //
    internal typealias KeyDetectionSegments<PitchType: PitchProtocol> = (starts: [ScoreTime], segments: [KeyDetector.Segment<PitchType>])
}
