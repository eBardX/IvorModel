// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkScopeMarkingTests {
}

// MARK: -

extension WorkScopeMarkingTests {
    private typealias Ornamentation = ScoreNotes.Ornamentation

    @Test
    func articulations_areNamedOneByOne() {
        #expect(Work.Scope.Marking.articulations == [.accent,
                                                     .breathMark,
                                                     .downBow,
                                                     .marcato,
                                                     .otherArticulation,
                                                     .pizzicato,
                                                     .staccato,
                                                     .tenuto,
                                                     .upBow])
    }

    @Test(arguments: [(Extra.accent, Work.Scope.Marking.accent, true),
                      (.breathMark, .breathMark, true),
                      (.downBow, .downBow, true),
                      (.marcato, .marcato, true),
                      (Extra(name: Extra.articulation.name, values: [.string("spiccato")]), .otherArticulation, true),
                      (.pizzicato, .pizzicato, true),
                      (.staccato, .staccato, true),
                      (.tenuto, .tenuto, true),
                      (.upBow, .upBow, true),
                      (Extra(name: Extra.fingering.name, values: [.string("2")]), .fingering, false),
                      (.harmonic, .harmonic, false),
                      (Extra(name: Extra.slurEnd.name, values: [.string("1")]), .slurEnd, false),
                      (.slurStart, .slurStart, false)])
    func isOn_extras(extra: Extra,
                     marking: Work.Scope.Marking,
                     isArticulation: Bool) throws {
        let found = try markings(extras: Extras(elements: [extra]))

        #expect(found == (isArticulation ? [.anyArticulation, marking] : [marking]))
    }

    @Test
    func isOn_ornaments() throws {
        let step = ScoreNotes.Ornament.Partner.step(.above, written: nil)

        #expect(try markings(Ornamentation(ornament: ScoreNotes.Ornament(sign: .trill, partner: step))) == [.anyOrnament, .trill])
        #expect(try markings(Ornamentation(ornament: ScoreNotes.Ornament(sign: .mordent, partner: step))) == [.anyOrnament, .mordent])
        #expect(try markings(Ornamentation(ornament: ScoreNotes.Ornament(sign: .tremolo(.unmeasured), partner: .repeat))) == [.anyOrnament, .tremolo])
        #expect(try markings(Ornamentation(ornament: ScoreNotes.Ornament(partner: step))) == [.anyOrnament])
        #expect(try markings(Ornamentation(graceBefore: graceFigure([.d4]))) == [.anyOrnament, .graceFigure])
        #expect(try markings(Ornamentation(graceAfter: graceFigure([.d4]))) == [.anyOrnament, .graceFigure])
        #expect(try markings(rollOrnamentation()) == [.anyOrnament, .roll])
        #expect(try markings(Ornamentation(fermata: Fermata())) == [.anyOrnament, .fermata])
        #expect(try markings(extras: Extras(elements: [.turn])) == [.anyOrnament, .turn])
    }

    @Test
    func isOn_plainNoteHasNone() throws {
        #expect(try markings().isEmpty)
    }
}
