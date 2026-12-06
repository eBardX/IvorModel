// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

//
// A part's muffles as rendered, each at its time in seconds: what the harp pedal checks and the
// pedaler ask when a wire string rings at a change.
//
internal struct RenderedHarpMuffles {

    // MARK: Internal Initializers

    //
    // `table` is the part's rendered muffle table; `seconds` gives a rendered time in seconds.
    //
    internal init<TimeType: TimeProtocol>(_ table: HarpMuffleTable<TimeType>,
                                          seconds: (TimeType) -> Number) {
        self.muffles = table.map { (seconds: seconds($0.time), muffle: $0.muffle) }
    }

    // MARK: Private Instance Properties

    private let muffles: [(seconds: Number, muffle: HarpMuffle)]
}

// MARK: -

extension RenderedHarpMuffles {

    // MARK: Internal Instance Methods

    //
    // Whether a muffle damps `string` after `start` (the string's attack, so not at it) and at or
    // before `end` (the change, so at it too: the hand and the foot move together).
    //
    internal func damps(_ string: HarpString,
                        after start: Number,
                        through end: Number,
                        wireStringTop: Pitch) -> Bool {
        muffles.contains { $0.seconds > start && $0.seconds <= end && $0.muffle.covers(string, wireStringTop: wireStringTop) }
    }
}

// MARK: - Sendable

extension RenderedHarpMuffles: Sendable {
}
