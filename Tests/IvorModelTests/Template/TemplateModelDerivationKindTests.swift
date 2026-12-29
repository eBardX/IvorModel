// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct TemplateModelDerivationKindTests {
}

// MARK: -

extension TemplateModelDerivationKindTests {
    @Test
    func codable() throws {
        typealias Kind = Template.Model<ScoreTime, Pitch>.Derivation.Kind

        let kinds: [Kind] = [.pruned(minimumCount: 3, lowestOrder: 1),
                             .statesRemoved([makeExactState(.c4), makeExactState(.a4, 2)], role: .pitch)]

        #expect(try codingRoundTrip(kinds) == kinds)
    }

    @Test
    func hashable() {
        typealias Kind = Template.Model<ScoreTime, Pitch>.Derivation.Kind

        let kinds: Set<Kind> = [.pruned(minimumCount: 2, lowestOrder: 1),
                                .pruned(minimumCount: 2, lowestOrder: 1),
                                .pruned(minimumCount: 1, lowestOrder: 2),
                                .statesRemoved([makeExactState(.c4)], role: .joint),
                                .statesRemoved([makeExactState(.c4)], role: .pitch)]

        #expect(kinds.count == 4)
    }
}
