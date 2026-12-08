// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

//
// Checks sounding frequencies against instruments' ranges, for the playability checks and
// anything else that must hear a range as the work plays it: each range is moved to sounding
// pitch through its instrument's transposition, then each bound to a frequency through the
// convert context's tuning system and pitch standard. A pitch is in a span if it's less than
// half a 12-TET semitone (50 cents) outside it, so a pitch whose nearest 12-TET semitone is in
// range is in range, whatever the tuning.
//
internal struct RangeChecker {

    // MARK: Internal Initializers

    //
    // `nil` if the context can't convert standard pitches to frequencies (no tuning system or
    // pitch standard, or a tuning system without standard notation): then no bound converts.
    //
    internal init?(context: Work.ConvertContext) {
        guard let convert = try? Work.makeStandardToAbsolutePitchConverter(with: context)
        else { return nil }

        self.convert = convert
    }

    // MARK: Private Instance Properties

    private let convert: ([Pitch]) -> [Frequency?]
}

// MARK: -

extension RangeChecker {

    // MARK: Internal Instance Methods

    //
    // The sounding bands of an instrument, or `nil` if it has no ranges or a bound can't be
    // moved or converted.
    //
    internal func bands(of profile: Instrument.Profile) -> Bands? {
        guard let sounding = profile.ranges?.sounding(through: profile.transposition)
        else { return nil }

        func frequencies(_ spans: [Instrument.Ranges.Span]) -> [ClosedRange<Double>]? {
            let bounds = convert(spans.flatMap { [$0.lowest, $0.highest] })
            var result: [ClosedRange<Double>] = []

            for index in spans.indices {
                guard let lowest = bounds[2 * index],
                      let highest = bounds[(2 * index) + 1],
                      lowest.doubleValue <= highest.doubleValue
                else { return nil }

                result.append(lowest.doubleValue...highest.doubleValue)
            }

            return result
        }

        guard let possible = frequencies(sounding.spans(for: .possible)),
              let professional = frequencies(sounding.spans(for: .professional)),
              let amateur = frequencies(sounding.spans(for: .amateur))
        else { return nil }

        return Bands(amateur: amateur,
                     possible: possible,
                     professional: professional)
    }
}
