// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTuning
import Testing

struct HarpPedalsTests {
}

// MARK: -

extension HarpPedalsTests {
    @Test
    func allNatural() {
        for letter in Pitch.Letter.allCases {
            #expect(HarpPedals.allNatural[letter: letter] == .natural)
        }
    }

    @Test
    func applying() {
        let pedals = HarpPedals.allNatural.applying(HarpPedals.Changes([.f: .sharp, .b: .flat]))

        #expect(pedals == HarpPedals(d: .natural,
                                     c: .natural,
                                     b: .flat,
                                     e: .natural,
                                     f: .sharp,
                                     g: .natural,
                                     a: .natural))
    }

    @Test
    func applying_noChanges() {
        let pedals = HarpPedalFixture.eFlatMajor

        #expect(pedals.applying(HarpPedals.Changes()) == pedals)
    }

    @Test
    func changes_diagramOrder() {
        let previous = HarpPedals.allNatural
        let pedals = HarpPedals(d: .sharp,
                                c: .natural,
                                b: .flat,
                                e: .natural,
                                f: .natural,
                                g: .flat,
                                a: .sharp)
        let changes = pedals.changes(from: previous)

        #expect(changes.letters == [.d, .b, .g, .a])
        #expect(changes == HarpPedals.Changes([.d: .sharp, .b: .flat, .g: .flat, .a: .sharp]))
        #expect(changes.description == "D♯ B♭ G♭ A♯")
    }

    @Test
    func changes_roundTrip() {
        let previous = HarpPedalFixture.eFlatMajor
        let pedals = HarpPedals(d: .sharp,
                                c: .natural,
                                b: .natural,
                                e: .flat,
                                f: .sharp,
                                g: .natural,
                                a: .flat)

        #expect(previous.applying(pedals.changes(from: previous)) == pedals)
    }

    @Test
    func changes_same() {
        #expect(HarpPedalFixture.eFlatMajor.changes(from: HarpPedalFixture.eFlatMajor).isEmpty)
    }

    @Test
    func codable_golden() throws {
        let encoder = JSONEncoder()

        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]

        let data = try encoder.encode(HarpPedalFixture.eFlatMajor)

        #expect(String(bytes: data, encoding: .utf8) == #""--^|^--^""#)
    }

    @Test
    func codable_rejectsInvalidPlain() {
        let data = Data(#""--^|^--""#.utf8)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(HarpPedals.self, from: data)
        }
    }

    @Test
    func codable_roundTrip() throws {
        let pedals = HarpPedals(d: .sharp,
                                c: .flat,
                                b: .natural,
                                e: .sharp,
                                f: .flat,
                                g: .natural,
                                a: .sharp)
        let data = try JSONEncoder().encode(pedals)

        #expect(try JSONDecoder().decode(HarpPedals.self, from: data) == pedals)
    }

    @Test
    func covers_anyOctave() {
        let pedals = HarpPedals.allNatural.applying(HarpPedals.Changes([.c: .flat]))

        #expect(pedals.covers("C♭1"))
        #expect(pedals.covers("C♭7"))
        #expect(!pedals.covers("C4"))
    }

    @Test
    func covers_doubleAccidentals() {
        for pedals in [HarpPedals.allNatural, HarpPedalFixture.allFlat, HarpPedalFixture.allSharp] {
            for letter in Pitch.Letter.allCases {
                for accidental in [Pitch.Accidental.doubleFlat, .doubleSharp] {
                    #expect(!pedals.covers(octave4Pitch(letter, accidental)))
                }
            }
        }
    }

    @Test
    func covers_everyLetterAndAccidental() {
        for letter in Pitch.Letter.allCases {
            for position in HarpPedals.Position.allCases {
                var pedals = HarpPedals.allNatural

                pedals[letter: letter] = position

                for accidental in [Pitch.Accidental.flat, .natural, .sharp] {
                    let expected = accidental == position.accidental

                    #expect(pedals.covers(octave4Pitch(letter, accidental)) == expected)
                }
            }
        }
    }

    @Test
    func covers_ignoresEnharmonicStrings() {
        let pedals = HarpPedals.allNatural.applying(HarpPedals.Changes([.e: .sharp,
                                                                        .f: .sharp]))

        #expect(!pedals.covers("F4"))
        #expect(pedals.covers("E♯4"))
        #expect(pedals.covers("F♯4"))
    }

    @Test
    func description() {
        #expect(HarpPedalFixture.eFlatMajor.description == "D♮ C♮ B♭ | E♭ F♮ G♮ A♭")
    }

    @Test
    func init_diagramOrder() {
        let pedals = HarpPedals(d: .flat,
                                c: .sharp,
                                b: .natural,
                                e: .flat,
                                f: .sharp,
                                g: .natural,
                                a: .flat)

        #expect(pedals[letter: .d] == .flat)
        #expect(pedals[letter: .c] == .sharp)
        #expect(pedals[letter: .b] == .natural)
        #expect(pedals[letter: .e] == .flat)
        #expect(pedals[letter: .f] == .sharp)
        #expect(pedals[letter: .g] == .natural)
        #expect(pedals[letter: .a] == .flat)
    }

    @Test
    func init_key_atonal() {
        #expect(HarpPedals(key: .atonal) == .allNatural)
    }

    @Test
    func init_key_cMajor() throws {
        let key = try #require(Key.diatonic(fifths: 0, mode: .major))

        #expect(HarpPedals(key: key) == .allNatural)
    }

    @Test
    func init_key_custom() throws {
        let key = try #require(Key(accidentals: [PitchClass.bFlat, .fSharp]))

        guard case .custom = key
        else { Issue.record("Expected a custom key"); return }

        #expect(HarpPedals(key: key) == HarpPedals(d: .natural,
                                                   c: .natural,
                                                   b: .flat,
                                                   e: .natural,
                                                   f: .sharp,
                                                   g: .natural,
                                                   a: .natural))
    }

    @Test
    func init_key_flat() throws {
        let key = try #require(Key.diatonic(fifths: -3, mode: .major))

        #expect(HarpPedals(key: key) == HarpPedalFixture.eFlatMajor)
    }

    @Test
    func init_key_sevenFlatsAndSharps() throws {
        let cFlat = try #require(Key.diatonic(fifths: -7, mode: .major))
        let cSharp = try #require(Key.diatonic(fifths: 7, mode: .major))

        #expect(HarpPedals(key: cFlat) == HarpPedalFixture.allFlat)
        #expect(HarpPedals(key: cSharp) == HarpPedalFixture.allSharp)
    }

    @Test
    func init_key_sharp() throws {
        let key = try #require(Key.diatonic(fifths: 4, mode: .major))

        #expect(HarpPedals(key: key) == HarpPedals(d: .sharp,
                                                   c: .sharp,
                                                   b: .natural,
                                                   e: .natural,
                                                   f: .sharp,
                                                   g: .sharp,
                                                   a: .natural))
    }

    @Test
    func letters() {
        #expect(HarpPedals.letters == [.d, .c, .b, .e, .f, .g, .a])
    }

    @Test
    func plain() {
        #expect(HarpPedals.allNatural.plain == "---|----")
        #expect(HarpPedalFixture.eFlatMajor.plain == "--^|^--^")
        #expect(HarpPedalFixture.allSharp.plain == "vvv|vvvv")
        #expect(HarpPedalFixture.allFlat.plain == "^^^|^^^^")
    }

    @Test
    func plain_invalid() {
        for plain in ["", "-------", "---|---", "---|-----", "----|---", "--#|----", "--- ----", "nnb|bnnb"] {
            #expect(HarpPedals(plain: plain) == nil)
        }
    }

    @Test
    func plain_roundTrip() {
        for pedals in [HarpPedals.allNatural, HarpPedalFixture.eFlatMajor, HarpPedalFixture.allFlat, HarpPedalFixture.allSharp] {
            #expect(HarpPedals(plain: pedals.plain) == pedals)
        }
    }

    @Test
    func subscript_set() {
        var pedals = HarpPedals.allNatural

        pedals[letter: .g] = .sharp

        #expect(pedals[letter: .g] == .sharp)
        #expect(pedals.changes(from: .allNatural) == HarpPedals.Changes([.g: .sharp]))
    }
}
