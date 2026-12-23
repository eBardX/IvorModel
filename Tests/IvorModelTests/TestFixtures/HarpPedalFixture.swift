// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers
import XestiTools

//
// Harp pedal settings, tables and parts shared by the harp pedal suites.
//
enum HarpPedalFixture {

    // MARK: Internal Type Properties

    static let allFlat = HarpPedals(d: .flat,
                                    c: .flat,
                                    b: .flat,
                                    e: .flat,
                                    f: .flat,
                                    g: .flat,
                                    a: .flat)

    static let allSharp = HarpPedals(d: .sharp,
                                     c: .sharp,
                                     b: .sharp,
                                     e: .sharp,
                                     f: .sharp,
                                     g: .sharp,
                                     a: .sharp)

    static let beforeTheBeatRules = InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat))

    static let bFlat = HarpPedals.allNatural.applying(HarpPedals.Changes([.b: .flat]))

    static let eFlatMajor = HarpPedals(d: .natural,
                                       c: .natural,
                                       b: .flat,
                                       e: .flat,
                                       f: .natural,
                                       g: .natural,
                                       a: .flat)

    static let extras = Extras(elements: [Extra(name: "tag")])

    static let fSharp = HarpPedals.allNatural.applying(HarpPedals.Changes([.f: .sharp]))

    static let harpInstrumentID = InstrumentID()

    static let lenientRules = HarpPedalRules(changeTime: positiveSeconds(1, 2))

    //
    // The settings of `makeTable()`, in order.
    //
    static let tableSettings = [HarpPedals.allNatural, fSharp, bFlat]

    // MARK: Internal Type Methods

    //
    // A quarter note of `first` at 0, F4 at 1/4, then `main` at 1/2 with a slashed grace note of
    // `grace` before it.
    //
    static func graceBeforeTheBeatPart(_ first: Pitch,
                                       _ main: Pitch,
                                       grace: Pitch,
                                       entries: [(time: Number, changes: String)]) throws -> Part<ScoreTime, Pitch> {
        try harpPart([WrittenNote(0, frac(1, 4), first),
                      WrittenNote(frac(1, 4), frac(1, 4), .f4),
                      WrittenNote(frac(1, 2), frac(1, 2), main, slashedGrace(grace))],
                     entries: entries)
    }

    //
    // Notes at 0, 2 and 4 (the last a half note, so the notes span 0…6), with `makeTable()`:
    // all natural at 0, F♯ at 2, B♭ at 4.
    //
    static func makePart() -> Part<ScoreTime, Pitch> {
        var part = Part<ScoreTime, Pitch>(name: "Harp", harpPedals: makeTable())

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .f4)
        part.strands[0].noteTable.insert(attack: 4, duration: 2, pitch: .b4)

        return part
    }

    //
    // All natural at 0, F♯ at 2, B♭ (F back to natural) at 4.
    //
    static func makeTable() -> HarpPedalTable<ScoreTime> {
        var table = HarpPedalTable<ScoreTime>()

        table.insert(time: 0, pedals: .allNatural)
        table.insert(time: 2, pedals: fSharp)
        table.insert(time: 4, pedals: bFlat)

        return table
    }

    //
    // A standard score-time work at ♩ = 60 of `part`, playing a harp with these rules.
    //
    static func pedalHarpWork(_ part: Part<ScoreTime, Pitch>,
                              rules: HarpPedalRules?,
                              isPedalHarp: Bool = true) -> Work {
        var part = part
        var harp = InstrumentCatalog.Entry.harp.instrument()

        harp.profile.isPedalHarp = isPedalHarp
        harp.profile.harpPedalRules = rules
        part.instrumentTable.insert(time: 0, instrumentID: harpInstrumentID)

        return Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                    instruments: [harpInstrumentID: harp],
                    defaultInstrumentID: harpInstrumentID)
    }

    //
    // F♯ then G♯ (both right foot) three quarter notes apart: three seconds at ♩ = 60, a second
    // and a half at ♩ = 120.
    //
    static func threeQuartersApartPart() throws -> Part<ScoreTime, Pitch> {
        try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (1, "G♯")])
    }

    //
    // A harp part with D♯ at 1/4 and C♯ at 1/2: two left-foot changes a second apart.
    //
    static func tightChangesPart() throws -> Part<ScoreTime, Pitch> {
        try harpPart([], entries: [(0, ""), (frac(1, 4), "D♯"), (frac(1, 2), "C♯")])
    }
}
