// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import Testing

struct RangeCheckerBandsTests {
}

// MARK: -

extension RangeCheckerBandsTests {
    @Test
    func side_belowTheLowestAndAboveTheHighestSpan() {
        let bands = RangeChecker.Bands(amateur: [200...400],
                                       possible: [100...800],
                                       professional: [150...600])

        #expect(bands.side(of: 90, for: .possible) == .below)
        #expect(bands.side(of: 900, for: .possible) == .above)
        #expect(bands.side(of: 190, for: .amateur) == .below)
        #expect(bands.side(of: 420, for: .amateur) == .above)
    }

    @Test
    func side_gapGoesToTheNearerSpan() {
        let bands = RangeChecker.Bands(amateur: [100...200, 400...800],
                                       possible: [100...200, 400...800],
                                       professional: [100...200, 400...800])

        #expect(bands.side(of: 250, for: .possible) == .above)
        #expect(bands.side(of: 350, for: .possible) == .below)
        #expect(bands.side(of: 300, for: .possible) == .below)          // 400 / 300 is less than 300 / 200
        #expect(bands.side(of: 282.842712474619, for: .possible) == .below) // equally near
        #expect(bands.side(of: 202, for: .possible) == nil)             // within 50 cents
        #expect(bands.side(of: 99, for: .possible) == nil)
        #expect(bands.side(of: 90, for: .possible) == .below)
        #expect(bands.side(of: 900, for: .possible) == .above)
    }

    @Test
    func side_noSpansIsNil() {
        let bands = RangeChecker.Bands(amateur: [],
                                       possible: [],
                                       professional: [])

        #expect(bands.side(of: 440, for: .possible) == nil)
    }

    @Test
    func side_withinToleranceOfEitherBoundIsInRange() {
        let bands = RangeChecker.Bands(amateur: [100...200],
                                       possible: [100...200],
                                       professional: [100...200])

        #expect(bands.side(of: 97.2, for: .possible) == nil)    // less than 50 cents below
        #expect(bands.side(of: 205.8, for: .possible) == nil)   // less than 50 cents above
        #expect(bands.side(of: 97.1, for: .possible) == .below) // more than 50 cents below
        #expect(bands.side(of: 205.9, for: .possible) == .above)
    }

    @Test
    func spans_perGrade() {
        let bands = RangeChecker.Bands(amateur: [200...400],
                                       possible: [100...800],
                                       professional: [150...600])

        #expect(bands.spans(for: .amateur) == [200...400])
        #expect(bands.spans(for: .possible) == [100...800])
        #expect(bands.spans(for: .professional) == [150...600])
    }
}
