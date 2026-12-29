// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing
import XestiMarkov

struct MarkovChainTransitionInvolvesTests {
}

// MARK: -

extension MarkovChainTransitionInvolvesTests {
    @Test
    func involves_noStates_isFalse() throws {
        let all = try transitions(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4])), .joint)

        #expect(!all.isEmpty)
        #expect(!all.contains { $0.involves([]) })
    }

    @Test
    func involves_source() throws {
        let (c, e, g) = (makeExactState(.c4), makeExactState(.e4), makeExactState(.g4))
        let all = try transitions(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4])), .joint)
        let opening = try #require(all.first { $0.source == .beginStates([c]) })
        let through = try #require(all.first { $0.source == .states([c, e]) })
        let closing = try #require(all.first { $0.source == .states([g]) && $0.target == .end })

        #expect(opening.involves([c]))
        #expect(!opening.involves([g]))
        #expect(through.involves([c]))
        #expect(through.involves([e]))
        #expect(closing.involves([g]))
        #expect(!closing.involves([c, e]))
    }

    @Test
    func involves_target() throws {
        let (c, e) = (makeExactState(.c4), makeExactState(.e4))
        let all = try transitions(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4])), .joint)
        let first = try #require(all.first { $0.source == .begin })
        let zeroth = try #require(all.first { $0.source == .zero && $0.target == .state(e) })

        #expect(first.involves([c]))
        #expect(!first.involves([e]))
        #expect(zeroth.involves([c, e]))
        #expect(!zeroth.involves([c]))
    }
}
