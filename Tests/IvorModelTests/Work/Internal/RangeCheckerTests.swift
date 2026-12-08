// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTuning
import Testing

struct RangeCheckerTests {
}

// MARK: -

extension RangeCheckerTests {
    @Test
    func bands_noRangesIsNil() throws {
        let checker = try #require(RangeChecker(context: .default))

        #expect(checker.bands(of: Instrument.Profile()) == nil)
    }

    @Test
    func bands_soundingThroughTransposition() throws {
        let checker = try #require(RangeChecker(context: .default))
        let bands = try #require(checker.bands(of: InstrumentCatalog.Entry.clarinetInBFlat.profile))

        // D3 and B♭6, sounding.
        #expect(abs(bands.possible[0].lowerBound - 146.832) < 0.01)
        #expect(abs(bands.possible[0].upperBound - 1_864.655) < 0.01)
        #expect(bands.amateur.count == 1)
    }

    @Test
    func init_needsStandardConversion() {
        #expect(RangeChecker(context: Work.ConvertContext()) == nil)
        #expect(RangeChecker(context: Work.ConvertContext().tuningSystem(EqualTemperament.edo12)) == nil)
        #expect(RangeChecker(context: Work.ConvertContext().tuningSystem(EqualTemperament.edo12).pitchStandard(.a440)) != nil)
    }
}
