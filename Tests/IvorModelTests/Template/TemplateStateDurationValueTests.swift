// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

struct TemplateStateDurationValueTests {
}

// MARK: -

extension TemplateStateDurationValueTests {
    @Test
    func codable() throws {
        let values: [StandardScoreState.DurationValue] = [.absolute(scoreDuration(2)), .relative(Number(numerator: 3, denominator: 2))]

        for value in values {
            let data = try JSONEncoder().encode(value)
            let decoded = try JSONDecoder().decode(StandardScoreState.DurationValue.self,
                                                   from: data)

            #expect(decoded == value)
        }
    }

    @Test
    func comparable_absoluteBeforeRelative() {
        #expect(StandardScoreState.DurationValue.absolute(scoreDuration(8)) < .relative(Number(numerator: 1, denominator: 2)))
        #expect(!(StandardScoreState.DurationValue.relative(Number(numerator: 1, denominator: 2)) < .absolute(scoreDuration(8))))
    }

    @Test
    func comparable_absoluteByDuration() {
        #expect(StandardScoreState.DurationValue.absolute(scoreDuration(1)) < .absolute(scoreDuration(2)))
        #expect(!(StandardScoreState.DurationValue.absolute(scoreDuration(2)) < .absolute(scoreDuration(2))))
    }

    @Test
    func comparable_relativeByRatio() {
        #expect(StandardScoreState.DurationValue.relative(1) < .relative(2))
        #expect(!(StandardScoreState.DurationValue.relative(2) < .relative(1)))
    }

    @Test
    func hashable() {
        let values: Set<StandardScoreState.DurationValue> = [.absolute(scoreDuration(1)), .absolute(scoreDuration(1)), .relative(1)]

        #expect(values.count == 2)
    }
}
