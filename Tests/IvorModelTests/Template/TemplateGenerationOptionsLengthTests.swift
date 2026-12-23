// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct TemplateGenerationOptionsLengthTests {
}

// MARK: -

extension TemplateGenerationOptionsLengthTests {
    @Test
    func codable() throws {
        let lengths: [StandardScoreOptions.Length] = [.duration(scoreDuration(8)), .noteCount(20)]

        for length in lengths {
            let data = try JSONEncoder().encode(length)
            let decoded = try JSONDecoder().decode(StandardScoreOptions.Length.self,
                                                   from: data)

            #expect(decoded == length)
        }
    }

    @Test
    func hashable() {
        let lengths: Set<StandardScoreOptions.Length> = [.duration(scoreDuration(8)), .duration(scoreDuration(8)), .noteCount(8)]

        #expect(lengths.count == 2)
    }

    @Test
    func isReached_duration() {
        let length = StandardScoreOptions.Length.duration(scoreDuration(4))

        #expect(!length.isReached(noteCount: 100, time: 3))
        #expect(length.isReached(noteCount: 0, time: 4))
        #expect(length.isReached(noteCount: 0, time: 5))
    }

    @Test
    func isReached_noteCount() {
        let length = StandardScoreOptions.Length.noteCount(3)

        #expect(!length.isReached(noteCount: 2, time: 100))
        #expect(length.isReached(noteCount: 3, time: 0))
    }

    @Test
    func isValid_duration() {
        #expect(StandardScoreOptions.Length.duration(scoreDuration(1)).isValid)
        #expect(!StandardScoreOptions.Length.duration(.zero).isValid)
    }

    @Test
    func isValid_noteCount() {
        #expect(StandardScoreOptions.Length.noteCount(1).isValid)
        #expect(!StandardScoreOptions.Length.noteCount(0).isValid)
        #expect(!StandardScoreOptions.Length.noteCount(-1).isValid)
    }
}
