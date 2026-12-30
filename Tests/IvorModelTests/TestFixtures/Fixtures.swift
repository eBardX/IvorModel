// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers
import XestiTools

enum Fixtures {
    //
    // The keys of an ascending E major scale, from E4 to E5.
    //
    static let eMajorKeys: [NoteNumber] = [64, 66, 68, 69, 71, 73, 75, 76]

    static let flute = instrumentID("Flute")

    //
    // The last six rows are the worked example: one bar of 6/8 — 𝅘𝅥𝅮. 𝅘𝅥𝅯 ♪ ♪ ♪ ♪.
    //
    static let gridCases: [GridCase] = [GridCase(entries: [(0, "3/4")],
                                                 pickup: frac(1, 4),
                                                 time: 0,
                                                 expected: ExpectedPosition(0, 3, 0, frac(1, 4))),
                                        GridCase(entries: [(0, "3/4")],
                                                 pickup: frac(1, 4),
                                                 time: frac(1, 4),
                                                 expected: ExpectedPosition(1, 1, 0, frac(1, 4))),
                                        GridCase(entries: [(0, "3/4")],
                                                 pickup: frac(1, 4),
                                                 time: 1,
                                                 expected: ExpectedPosition(2, 1, 0, frac(1, 4))),
                                        GridCase(entries: [(0, "4/4"), (frac(3, 4), "4/4")],
                                                 pickup: 0,
                                                 time: frac(1, 2),
                                                 expected: ExpectedPosition(1, 3, 0, frac(1, 4))),
                                        GridCase(entries: [(0, "4/4"), (frac(3, 4), "4/4")],
                                                 pickup: 0,
                                                 time: frac(3, 4),
                                                 expected: ExpectedPosition(2, 1, 0, frac(1, 4))),
                                        GridCase(entries: [(0, "2+2+3/8")],
                                                 pickup: 0,
                                                 time: frac(1, 2),
                                                 expected: ExpectedPosition(1, 3, 0, frac(3, 8))),
                                        GridCase(entries: [(0, "2+2+3/8")],
                                                 pickup: 0,
                                                 time: frac(5, 8),
                                                 expected: ExpectedPosition(1, 3, frac(1, 8), frac(3, 8))),
                                        GridCase(entries: [(0, "free"), (frac(5, 2), "4/4")],
                                                 pickup: 0,
                                                 time: 1,
                                                 expected: ExpectedPosition(1, nil, 1, nil)),
                                        GridCase(entries: [(0, "free"), (frac(5, 2), "4/4")],
                                                 pickup: 0,
                                                 time: frac(5, 2),
                                                 expected: ExpectedPosition(2, 1, 0, frac(1, 4))),
                                        GridCase(entries: [(0, "4/3")],
                                                 pickup: 0,
                                                 time: frac(1, 2),
                                                 expected: ExpectedPosition(1, 2, frac(1, 6), frac(1, 3))),
                                        GridCase(entries: [(1, "3/4")],
                                                 pickup: 0,
                                                 time: frac(1, 2),
                                                 expected: nil),
                                        GridCase(entries: [(0, "6/8")],
                                                 pickup: 0,
                                                 time: 0,
                                                 expected: ExpectedPosition(1, 1, 0, frac(3, 8))),
                                        GridCase(entries: [(0, "6/8")],
                                                 pickup: 0,
                                                 time: frac(3, 16),
                                                 expected: ExpectedPosition(1, 1, frac(3, 16), frac(3, 8))),
                                        GridCase(entries: [(0, "6/8")],
                                                 pickup: 0,
                                                 time: frac(1, 4),
                                                 expected: ExpectedPosition(1, 1, frac(1, 4), frac(3, 8))),
                                        GridCase(entries: [(0, "6/8")],
                                                 pickup: 0,
                                                 time: frac(3, 8),
                                                 expected: ExpectedPosition(1, 2, 0, frac(3, 8))),
                                        GridCase(entries: [(0, "6/8")],
                                                 pickup: 0,
                                                 time: frac(1, 2),
                                                 expected: ExpectedPosition(1, 2, frac(1, 8), frac(3, 8))),
                                        GridCase(entries: [(0, "6/8")],
                                                 pickup: 0,
                                                 time: frac(5, 8),
                                                 expected: ExpectedPosition(1, 2, frac(1, 4), frac(3, 8)))]

    static let gridTables: [GridTable] = [GridTable(entries: [(0, "3/4")], pickup: frac(1, 4)),
                                          GridTable(entries: [(0, "3/4")], pickup: frac(1, 8)),
                                          GridTable(entries: [(0, "4/4"), (frac(3, 4), "4/4")], pickup: 0),
                                          GridTable(entries: [(0, "2+2+3/8")], pickup: 0),
                                          GridTable(entries: [(0, "free"), (frac(5, 2), "4/4")], pickup: 0),
                                          GridTable(entries: [(0, "4/3"), (frac(8, 3), "7/12")], pickup: 0),
                                          GridTable(entries: [(1, "3/4")], pickup: 0),
                                          GridTable(entries: [(0, "6/8"), (frac(7, 8), "3+2/8"), (2, "free"), (3, "5/8")], pickup: frac(1, 8)),
                                          GridTable(entries: [(0, "3/4"), (frac(1, 4), "2/4")], pickup: frac(1, 4))]

    //
    // Every instrument the fixtures and tests refer to by ID, with the definition each names.
    //
    static let instruments = makeInstruments("Flute", "Guitar", "Oboe", "Piano", "Piccolo", "Vanilla", "Violin")

    //
    // Down a perfect fourth to up an augmented fourth, without the unison.
    //
    static let keyboardTranspositions: [Template.AnalysisOptions.Transposition] = [5, 4, 3, 2, 1].map { descending($0) }
        + [1, 2, 3, 4, 5, 6].map { ascending($0) }

    static let leftPan = Pan(horizontal: -45)

    //
    // Four notes and a rest, with every pitch, duration, interval and ratio different.
    //
    static let melodyWithRest: [(Number, Number, Pitch)] = [(0, 1, .c4),
                                                            (1, 2, .d4),
                                                            (Number(numerator: 7, denominator: 2), 3, .f4),
                                                            (Number(numerator: 13, denominator: 2), Number(numerator: 5, denominator: 2), .b4)]

    static let oboe = instrumentID("Oboe")

    //
    // Every pitch and duration different, so each context leads to one place: the source itself.
    //
    static let phraseMelody: [(Number, Number, Pitch)] = [(0, 1, .c4),
                                                          (1, 2, .e4),
                                                          (3, Number(numerator: 1, denominator: 2), .g4),
                                                          (Number(numerator: 7, denominator: 2), 3, .b4)]

    //
    // A bar of 7/8 felt as 2+2+3.
    //
    static let pulse223 = [frac(1, 4), frac(1, 4), frac(3, 8)].map(scoreDuration)

    //
    // A bar of 7/8 felt as 3+2+2.
    //
    static let pulse322 = [frac(3, 8), frac(1, 4), frac(1, 4)].map(scoreDuration)

    //
    // Five rising pitches, each with its own duration.
    //
    static let risingScale: [(Number, Number, Pitch)] = [(0, 1, .c4),
                                                         (1, 2, .d4),
                                                         (3, 3, .e4),
                                                         (6, 4, .f4),
                                                         (10, 5, .g4)]

    static let silence = Dynamic(numberValue: 0)!   // swiftlint:disable:this force_unwrapping

    static let slowTempo = Tempo(96)

    //
    // A melody that returns to its notes by different ways, so that a chain learned from it
    // branches at orders 1 and 2.
    //
    static let seedMelody: [(Number, Number, Pitch)] = [(0, 1, .c4),
                                                        (1, 1, .e4),
                                                        (2, 2, .g4),
                                                        (4, 1, .c4),
                                                        (5, 1, .e4),
                                                        (6, 1, .a4),
                                                        (7, 1, .g4),
                                                        (8, 1, .c4),
                                                        (9, 2, .g4),
                                                        (11, 1, .e4),
                                                        (12, 1, .c4),
                                                        (13, 1, .e4),
                                                        (14, 1, .c4),
                                                        (15, 2, .g4)]

    static let threeNoteMelody: [(Number, Number, Pitch)] = [(0, 1, .c4), (1, 1, .e4), (2, 2, .g4)]

    static let vanilla = instrumentID("Vanilla")
}
