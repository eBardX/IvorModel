// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTuning
import Testing

struct HarpPedalsPositionTests {
}

// MARK: -

extension HarpPedalsPositionTests {
    @Test
    func accidental() {
        #expect(HarpPedals.Position.flat.accidental == .flat)
        #expect(HarpPedals.Position.natural.accidental == .natural)
        #expect(HarpPedals.Position.sharp.accidental == .sharp)
    }

    @Test
    func accidental_roundTrip() {
        for position in HarpPedals.Position.allCases {
            #expect(HarpPedals.Position(position.accidental) == position)
        }
    }

    @Test
    func allCases() {
        #expect(HarpPedals.Position.allCases == [.flat, .natural, .sharp])
    }

    @Test
    func codable_rawValues() throws {
        let data = try JSONEncoder().encode([HarpPedals.Position.flat, .natural, .sharp])

        #expect(String(bytes: data, encoding: .utf8) == #"["flat","natural","sharp"]"#)
    }

    @Test
    func init_accidental() {
        #expect(HarpPedals.Position(Pitch.Accidental.flat) == .flat)
        #expect(HarpPedals.Position(Pitch.Accidental.natural) == .natural)
        #expect(HarpPedals.Position(Pitch.Accidental.sharp) == .sharp)
    }

    @Test
    func init_doubleAccidentals() {
        #expect(HarpPedals.Position(Pitch.Accidental.doubleFlat) == nil)
        #expect(HarpPedals.Position(Pitch.Accidental.doubleSharp) == nil)
    }
}
