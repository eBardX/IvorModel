// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
import IvorModel
import Testing

struct InstrumentProfileClefTests {
}

// MARK: -

extension InstrumentProfileClefTests {
    @Test(arguments: [(InstrumentCatalog.Entry.tenor, Instrument.Clef.treble8vb, true),
                      (InstrumentCatalog.Entry.tenor, Instrument.Clef.bass, true),
                      (InstrumentCatalog.Entry.tenor, Instrument.Clef.treble, false),
                      (InstrumentCatalog.Entry.guitar, Instrument.Clef.treble8vb, true),
                      (InstrumentCatalog.Entry.guitar, Instrument.Clef.bass, false),
                      (InstrumentCatalog.Entry.doubleBass, Instrument.Clef.bass, false),
                      (InstrumentCatalog.Entry.clarinetInBFlat, Instrument.Clef.treble8vb, false),
                      (InstrumentCatalog.Entry.violin, Instrument.Clef.treble8vb, false)])
    func readsAtPitch(entry: InstrumentCatalog.Entry,
                      clef: Instrument.Clef,
                      expected: Bool) {
        #expect(entry.instrument().profile.readsAtPitch(in: clef) == expected)
    }
}
