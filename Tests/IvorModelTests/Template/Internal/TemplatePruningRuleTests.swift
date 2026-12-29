// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing
import XestiMarkov

struct TemplatePruningRuleTests {
}

// MARK: -

extension TemplatePruningRuleTests {
    @Test
    func init_lowestValidValues() throws {
        let rule = try Template.PruningRule(minimumCount: 2, lowestOrder: 1)

        #expect(rule.lowestOrder == 1)
        #expect(rule.minimumCount == 2)
    }

    @Test(arguments: [(1, 1), (0, 2), (2, 0), (2, -1)])
    func init_tooLow_throws(_ minimumCount: Int,
                            _ lowestOrder: Int) {
        #expect(throws: Template.Error.invalidPruning) {
            try Template.PruningRule(minimumCount: minimumCount, lowestOrder: lowestOrder)
        }
    }

    @Test
    func keeps_lowestOrder1_keepsOnlyTheBeginningAndTheEndThere() throws {
        let rule = try Template.PruningRule(minimumCount: 2, lowestOrder: 1)
        let kept = try transitions(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4])), .joint).filter(rule.keeps)

        #expect(kept.filter { $0.source.order == 0 }.count == 3)
        #expect(!kept.contains { $0.source.order == 2 })

        let first = kept.filter { $0.source.order == 1 }

        #expect(first.count == 2)
        #expect(first.contains { $0.source == .begin && $0.target == .state(makeExactState(.c4)) })
        #expect(first.contains { $0.source == .states([makeExactState(.g4)]) && $0.target == .end })
    }

    @Test
    func keeps_transitionsSeenOftenEnough() throws {
        let rule = try Template.PruningRule(minimumCount: 2, lowestOrder: 2)
        let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4, .c4, .e4, .g4]))
        let kept = try transitions(of: template, .joint).filter { $0.source.order == 2 && rule.keeps($0) }

        //
        // Only C E to G comes twice.
        //
        #expect(kept.map(\.source) == [.states([makeExactState(.c4), makeExactState(.e4)])])
        #expect(kept.map(\.target) == [.state(makeExactState(.g4))])
        #expect(kept.map(\.weight) == [2])
    }
}
