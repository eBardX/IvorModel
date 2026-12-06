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

    //
    // The settings of `makeTable()`, in order.
    //
    static let tableSettings = [HarpPedals.allNatural, fSharp, bFlat]

    // MARK: Internal Type Methods

    //
    // Notes at 0, 2 and 4 (the last a half note, so the notes span 0…6), with `makeTable()`:
    // all natural at 0, F♯ at 2, B♭ at 4.
    //
    static func makePart() -> Part<BeatTime, Pitch> {
        var part = Part<BeatTime, Pitch>(name: "Harp", harpPedals: makeTable())

        part.strands[0].noteTable.insert(attack: 0, duration: 1, pitch: .c4)
        part.strands[0].noteTable.insert(attack: 2, duration: 1, pitch: .f4)
        part.strands[0].noteTable.insert(attack: 4, duration: 2, pitch: .b4)

        return part
    }

    //
    // All natural at 0, F♯ at 2, B♭ (F back to natural) at 4.
    //
    static func makeTable() -> HarpPedalTable<BeatTime> {
        var table = HarpPedalTable<BeatTime>()

        table.insert(time: 0, pedals: .allNatural)
        table.insert(time: 2, pedals: fSharp)
        table.insert(time: 4, pedals: bFlat)

        return table
    }

    //
    // F♯ then G♯ (both right foot) three quarter notes apart: three seconds at ♩ = 60, a second
    // and a half at ♩ = 120.
    //
    static func threeQuartersApartPart() throws -> Part<BeatTime, Pitch> {
        try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (1, "G♯")])
    }
}
