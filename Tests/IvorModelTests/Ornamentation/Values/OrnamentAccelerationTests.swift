// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import Testing
import XestiNumbers

struct OrnamentAccelerationTests {
}

// MARK: -

extension OrnamentAccelerationTests {
    @Test
    func codable_rejectsInvalidValue() throws {
        let data = try JSONEncoder().encode(Number(0))

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(OrnamentAcceleration.self, from: data)
        }
    }

    @Test
    func codable_roundTrip() throws {
        let value = try #require(OrnamentAcceleration(numberValue: 2))

        #expect(try codingRoundTrip(value) == value)
    }

    @Test
    func hashable() throws {
        let value = try #require(OrnamentAcceleration(numberValue: 2))

        #expect(Set([value, value]).count == 1)
    }

    @Test
    func init_bounds() {
        #expect(OrnamentAcceleration(numberValue: 0) == nil)
        #expect(OrnamentAcceleration(numberValue: -1) == nil)
        #expect(OrnamentAcceleration(numberValue: frac(1, 9)) == nil)
        #expect(OrnamentAcceleration(numberValue: frac(1, 8)) != nil)
        #expect(OrnamentAcceleration(numberValue: 1) != nil)
        #expect(OrnamentAcceleration(numberValue: 8) != nil)
        #expect(OrnamentAcceleration(numberValue: 9) == nil)
    }

    @Test
    func isValid_rejectsIrrational() {
        #expect(!OrnamentAcceleration.isValid(Number(floatLiteral: .infinity)))
    }
}
