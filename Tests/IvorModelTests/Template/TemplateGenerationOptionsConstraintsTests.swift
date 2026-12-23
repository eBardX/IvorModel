// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

struct TemplateGenerationOptionsConstraintsTests {
}

// MARK: -

extension TemplateGenerationOptionsConstraintsTests {
    @Test
    func allows_allowedPitches() {
        let constraints = StandardScoreOptions.Constraints(allowedPitches: [.c4, .e4])

        #expect(constraints.allows(NoteEvent(pitches: [.c4, .e4], duration: scoreDuration(1))))
        #expect(!constraints.allows(NoteEvent(pitches: [.c4, .d4], duration: scoreDuration(1))))
    }

    @Test
    func allows_emptyConstraints_allowsEverything() {
        let constraints = StandardScoreOptions.Constraints()

        #expect(constraints.allows(NoteEvent(pitches: [.c0], duration: scoreDuration(100))))
        #expect(constraints.allows(NoteEvent(tiedPitches: [], duration: scoreDuration(100))))
    }

    @Test
    func allows_maximumDuration_appliesToNotesAndRests() {
        let constraints = StandardScoreOptions.Constraints(maximumDuration: scoreDuration(2))

        #expect(constraints.allows(NoteEvent(pitches: [.c4], duration: scoreDuration(2))))
        #expect(!constraints.allows(NoteEvent(pitches: [.c4], duration: scoreDuration(3))))
        #expect(!constraints.allows(NoteEvent(tiedPitches: [], duration: scoreDuration(3))))
    }

    @Test
    func allows_pitchRange() {
        let constraints = StandardScoreOptions.Constraints(pitchRange: Pitch.c4...Pitch.g4)

        #expect(constraints.allows(NoteEvent(pitches: [.c4, .g4], duration: scoreDuration(1))))
        #expect(!constraints.allows(NoteEvent(pitches: [.c4, .a4], duration: scoreDuration(1))))
    }

    @Test
    func allows_restsDisallowed() {
        let constraints = StandardScoreOptions.Constraints(allowsRests: false)

        #expect(!constraints.allows(NoteEvent(tiedPitches: [], duration: scoreDuration(1))))
        #expect(constraints.allows(NoteEvent(pitches: [.c4], duration: scoreDuration(1))))
    }

    @Test
    func allowsDuration_maximumRestDuration_onlyAppliesToRests() {
        let constraints = StandardScoreOptions.Constraints(maximumRestDuration: scoreDuration(1))

        #expect(constraints.allowsDuration(scoreDuration(1), isRest: true))
        #expect(!constraints.allowsDuration(scoreDuration(2), isRest: true))
        #expect(constraints.allowsDuration(scoreDuration(2), isRest: false))
    }

    @Test
    func allowsPitches_emptyPitches_isAllowed() {
        let constraints = StandardScoreOptions.Constraints(pitchRange: Pitch.c4...Pitch.g4,
                                                           allowedPitches: [.c4])

        #expect(constraints.allowsPitches([]))
    }

    @Test
    func codable() throws {
        let original = StandardScoreOptions.Constraints(pitchRange: Pitch.c4...Pitch.c5,
                                                        allowedPitches: [.c4, .g4],
                                                        maximumDuration: scoreDuration(4),
                                                        allowsRests: false,
                                                        maximumRestDuration: scoreDuration(1))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(StandardScoreOptions.Constraints.self,
                                               from: data)

        #expect(decoded == original)
    }

    @Test
    func hashable() {
        let constraints: Set = [StandardScoreOptions.Constraints(),
                                StandardScoreOptions.Constraints(),
                                StandardScoreOptions.Constraints(allowsRests: false)]

        #expect(constraints.count == 2)
    }

    @Test
    func isEmpty_default() {
        #expect(StandardScoreOptions.Constraints().isEmpty)
    }

    @Test
    func isEmpty_eachConstraint_makesNonEmpty() {
        #expect(!StandardScoreOptions.Constraints(pitchRange: Pitch.c4...Pitch.c5).isEmpty)
        #expect(!StandardScoreOptions.Constraints(allowedPitches: []).isEmpty)
        #expect(!StandardScoreOptions.Constraints(maximumDuration: scoreDuration(1)).isEmpty)
        #expect(!StandardScoreOptions.Constraints(allowsRests: false).isEmpty)
        #expect(!StandardScoreOptions.Constraints(maximumRestDuration: scoreDuration(1)).isEmpty)
    }
}
