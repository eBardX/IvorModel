// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct RendererOrnamentTests {
}

// MARK: -

extension RendererOrnamentTests {
    @Test
    func pieces_aMordentSoundsItsPartnerOnce() throws {
        let mordent = try ornament(.mordent, .step(.above, written: nil), ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 32))))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(ornament: mordent))])])
        let pieces = renderer.pieces(of: 0, from: 0, to: frac(1, 4))

        #expect(pieces.map(\.partner) == [nil, [.d4], nil])
        #expect(pieces.map(\.start) == [0, frac(1, 32), frac(1, 16)])
        #expect(pieces.last?.end == frac(1, 4))
    }

    @Test
    func pieces_anAcceleratingCountKeepsItsNotes() throws {
        let execution = try ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 32)),
                                                         extent: .count(#require(AlternationCount(uintValue: 2))),
                                                         acceleration: OrnamentAcceleration(numberValue: 2))
        let mordent = try ornament(.mordent, .step(.above, written: nil), execution)
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, 1, .c4, ScoreNotes.Ornamentation(ornament: mordent))])])
        let pieces = renderer.pieces(of: 0, from: 0, to: 1)
        let squeezed = renderer.pieces(of: 0, from: 0, to: frac(1, 16))

        #expect(pieces.map(\.partner) == [nil, [.d4], nil, [.d4], nil])
        #expect(abs(pieces[0].end.doubleValue * 32 - 1) < 0.001)
        #expect(abs((pieces[3].end - pieces[3].start).doubleValue * 64 - 1) < 0.001)
        #expect(pieces.last?.end == 1)
        #expect(squeezed.count == 5)
        #expect(squeezed[4].start == frac(1, 32))
    }

    @Test(arguments: [(3, 2), (4, 1), (1, 2), (1, 4)])
    func pieces_anAccelerationChangesTheLengthsGeometrically(_ numerator: Int,
                                                             _ denominator: Int) throws {
        let multiple = Double(numerator) / Double(denominator)
        let acceleration = OrnamentAcceleration(numberValue: frac(numerator, denominator))
        let trill = try ornament(.trill, .step(.above, written: nil), ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 32)),
                                                                                                   acceleration: acceleration))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, 2, .c4, ScoreNotes.Ornamentation(ornament: trill))])])
        let pieces = renderer.pieces(of: 0, from: 0, to: 2)
        let lengths = pieces.map { ($0.end - $0.start).doubleValue }

        //
        // It fills the note from end to end, starting and ending on the main note, at about its
        // rate to begin with.
        //
        #expect(pieces.last?.end == 2)
        #expect(zip(pieces, pieces.dropFirst()).allSatisfy { $0.end == $1.start })
        #expect(pieces.count.isMultiple(of: 2) == false)
        #expect(pieces.last?.partner == nil)
        #expect(abs(lengths[0] * 32 - 1) < 0.05)
        #expect(abs(lengths[0] / lengths[lengths.count - 1] / multiple - 1) < 0.001)

        let ratio = pow(multiple, -1 / Double(lengths.count - 1))

        #expect(zip(lengths, lengths.dropFirst()).allSatisfy { abs($1 / $0 / ratio - 1) < 0.001 })
        #expect((pieces.count > 65) == (multiple > 1))
    }

    @Test
    func pieces_anAccelerationOfOneIsSteady() throws {
        let steady = ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 32)))
        let one = ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 32)),
                                               acceleration: OrnamentAcceleration(numberValue: 1))
        let starts = try [steady, one].map { execution in
            let trill = try ornament(.trill, .step(.above, written: nil), execution)
            let renderer = try makeRenderer([renderingPart([WrittenNote(0, 1, .c4, ScoreNotes.Ornamentation(ornament: trill))])])

            return renderer.pieces(of: 0, from: 0, to: 1).map(\.start)
        }

        #expect(starts[0].count == 33)
        #expect(starts[0] == starts[1])
    }

    @Test
    func pieces_aRatePerSecondFollowsTheTempo() throws {
        let trill = try ornament(.trill, .step(.above, written: nil), ScoreNotes.OrnamentExecution(rate: .perSecond(notesPerSecond(4))))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(5, 16), .c4, ScoreNotes.Ornamentation(ornament: trill))])])

        //
        // At ♩ = 60, 1.25 seconds at 4 per second is 5 notes.
        //
        #expect(renderer.pieces(of: 0, from: 0, to: frac(5, 16)).count == 5)
    }

    @Test
    func pieces_aTrillFillsTheSpanWithAnOddCount() throws {
        let ornamentation = try ScoreNotes.Ornamentation(ornament: ornament(.trill, .step(.above, written: nil)))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(5, 16), .c4, ornamentation)])])
        let pieces = renderer.pieces(of: 0, from: 0, to: frac(5, 16))

        //
        // 1.25 seconds at 12 per second is 15 notes, starting and ending on C.
        //
        #expect(pieces.count == 15)
        #expect(pieces.first?.partner == nil)
        #expect(pieces.last?.partner == nil)
        #expect(pieces[1].partner == [.d4])
    }

    @Test
    func pieces_aWrittenPartnerIsUsed() throws {
        let trill = try ornament(.trill, .step(.above, written: "D♭4"), ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 12))))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(ornament: trill))])])

        #expect(renderer.pieces(of: 0, from: 0, to: frac(1, 4)).map(\.partner) == [nil, ["D♭4"], nil])
    }

    @Test
    func pieces_theStepFollowsTheKey() throws {
        let trill = try ornament(.trill, .step(.above, written: nil), ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 12))))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .e4, ScoreNotes.Ornamentation(ornament: trill))])],
                                        keyTable: makeKeyTable([(0, -1)]))

        #expect(renderer.pieces(of: 0, from: 0, to: frac(1, 4)).map(\.partner) == [nil, [.f4], nil])
    }

    @Test
    func pieces_withoutAnOrnamentIsOnePiece() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 2), .c4)])])
        let pieces = renderer.pieces(of: 0, from: frac(1, 8), to: frac(1, 2))

        #expect(pieces.map(\.start) == [frac(1, 8)])
        #expect(pieces.map(\.end) == [frac(1, 2)])
        #expect(pieces.map(\.partner) == [nil])
    }

    @Test
    func pieces_withoutASignOrStepTakesTheTremoloRules() throws {
        let alternation = try ornament(nil, .pitches([.g4]))
        let rules = InterpretationRules(trill: OrnamentRules(rate: notesPerSecond(16)),
                                        tremolo: OrnamentRules(rate: notesPerSecond(4)))
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(ornament: alternation))],
                                                       rules: rules)])
        let pieces = renderer.pieces(of: 0, from: 0, to: frac(1, 4))

        #expect(pieces.count == 4)
        #expect(pieces[1].partner == [.g4])
    }
}
