// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument

extension RangeChecker {

    // MARK: Internal Nested Types

    //
    // An instrument's sounding ranges as frequencies, in hertz: for each grade, its spans in
    // ascending order.
    //
    internal struct Bands {

        // MARK: Internal Instance Properties

        internal let amateur: [ClosedRange<Double>]
        internal let possible: [ClosedRange<Double>]
        internal let professional: [ClosedRange<Double>]
    }
}

// MARK: -

extension RangeChecker.Bands {

    // MARK: Internal Instance Methods

    //
    // Which side of `grade`'s range `frequency` falls outside, or `nil` if it's in range (less
    // than 50 cents outside some span). In a gap between two spans, it's below the span above if
    // it's at least as near that span, otherwise above the span below.
    //
    internal func side(of frequency: Double,
                       for grade: Instrument.Grade) -> Work.PlayabilityIssue.Side? {
        let spans = spans(for: grade)

        guard let first = spans.first,
              let last = spans.last
        else { return nil }

        if frequency <= first.lowerBound / Self.tolerance {
            return .below
        }

        if frequency >= last.upperBound * Self.tolerance {
            return .above
        }

        for (lower, upper) in zip(spans, spans.dropFirst()) {
            guard frequency >= lower.upperBound * Self.tolerance,
                  frequency <= upper.lowerBound / Self.tolerance
            else { continue }

            return frequency / lower.upperBound < upper.lowerBound / frequency ? .above : .below
        }

        return nil
    }

    //
    // The spans of `grade`, falling back as the instrument's ranges do.
    //
    internal func spans(for grade: Instrument.Grade) -> [ClosedRange<Double>] {
        switch grade {
        case .amateur:
            amateur

        case .possible:
            possible

        case .professional:
            professional
        }
    }

    // MARK: Private Type Properties

    //
    // Half a 12-TET semitone as a frequency ratio: 2^(1/24).
    //
    private static let tolerance = 1.0293022366434921
}
