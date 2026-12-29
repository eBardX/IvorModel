// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing

struct TemplateModelDerivationTests {
}

// MARK: -

extension TemplateModelDerivationTests {
    @Test
    func codable() throws {
        let original = Template.Model<ScoreTime, Pitch>.Derivation(kind: .statesRemoved([makeExactState(.a4)], role: .joint),
                                                                   transitionCount: 5,
                                                                   sourceCount: 2)

        #expect(try codingRoundTrip(original) == original)
    }

    @Test
    func hashable() {
        typealias Derivation = Template.Model<ScoreTime, Pitch>.Derivation

        let kind = Derivation.Kind.pruned(minimumCount: 2, lowestOrder: 2)
        let derivations: Set = [Derivation(kind: kind, transitionCount: 5, sourceCount: 1),
                                Derivation(kind: kind, transitionCount: 5, sourceCount: 1),
                                Derivation(kind: kind, transitionCount: 5, sourceCount: 2),
                                Derivation(kind: kind, transitionCount: 6, sourceCount: 1)]

        #expect(derivations.count == 3)
    }

    @Test
    func init_storesValues() {
        let derivation = Template.Model<ScoreTime, Pitch>.Derivation(kind: .pruned(minimumCount: 3, lowestOrder: 1),
                                                                     transitionCount: 5,
                                                                     sourceCount: 2)

        #expect(derivation.kind == .pruned(minimumCount: 3, lowestOrder: 1))
        #expect(derivation.sourceCount == 2)
        #expect(derivation.transitionCount == 5)
    }
}
