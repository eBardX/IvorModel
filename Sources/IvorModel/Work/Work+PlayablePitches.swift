// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorTuning

extension Work {

    // MARK: Public Type Methods

    /// Returns those of the given pitches that an instrument can play.
    ///
    /// This goes by the instrument’s possible range, as ``playabilityIssues(context:)`` does:
    /// pitches are compared as they sound, and one that’s less than 50 cents outside the range is
    /// in it.
    ///
    /// - Parameter pitches:        The pitches, as a work has them, in any order.
    /// - Parameter instrument:     The instrument.
    /// - Parameter context:        The context that gives pitches their frequencies.
    ///
    /// - Returns:  The pitches in range, in the order given; or `nil` if the instrument has no
    ///             ranges, or `context` can’t compare them with these pitches.
    public static func pitches<PitchType: PitchProtocol>(_ pitches: [PitchType],
                                                         playableOn instrument: Instrument,
                                                         context: ConvertContext) -> [PitchType]? {
        guard let bands = RangeChecker(context: context)?.bands(of: instrument.profile),
              let frequency = frequencyConverter(for: PitchType.self,
                                                 context: context)
        else { return nil }

        return pitches.filter { pitch in
            frequency(pitch).map { bands.side(of: $0.doubleValue, for: .possible) == nil } ?? false
        }
    }

    // MARK: Internal Type Methods

    //
    // How each kind of pitch converts to a frequency through `context`, or `nil` if it can't.
    //
    internal static func frequencyConverter<PitchType: PitchProtocol>(for type: PitchType.Type,
                                                                      context: ConvertContext) -> ((PitchType) -> Frequency?)? {
        if PitchType.self == Frequency.self {
            return { $0 as? Frequency }
        }

        if PitchType.self == NoteNumber.self {
            guard let convert = try? makeKeyboardToAbsolutePitchConverter(with: context)
            else { return nil }

            return { pitch in (pitch as? NoteNumber).flatMap { convert([$0])[0] } }
        }

        guard let convert = try? makeStandardToAbsolutePitchConverter(with: context)
        else { return nil }

        return { pitch in (pitch as? Pitch).flatMap { convert([$0])[0] } }
    }
}
