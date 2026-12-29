// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers

struct TemplateRemoveStatesTests {
}

// MARK: -

extension TemplateRemoveStatesTests {
    @Test
    func removingStates_dropsEveryTransitionThatInvolvesThem() throws {
        let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .a4, .e4, .c4, .e4, .g4]))
        let removed = try template.removingStates([makeExactState(.a4), makeExactState(.b4)], from: .joint, name: " No\n A ")
        let before = try transitions(of: template, .joint)
        let after = try transitions(of: removed, .joint)
        let preview = try #require(standardScoreModel(of: template).removalPreview(of: [makeExactState(.a4), makeExactState(.b4)],
                                                                                   from: .joint))

        #expect(try standardScoreStates(of: removed, .joint) == [makeExactState(.c4), makeExactState(.e4), makeExactState(.g4)])
        #expect(!after.contains { "\($0.source)\($0.target)".contains("\(makeExactState(.a4))") })
        #expect(before.count - after.count == preview.transitionCount)
        #expect(removed.name == "No A")
        #expect(removed.sources == template.sources)

        //
        // B4 isn't in the chain, so the record leaves it out.
        //
        #expect(try derivations(of: removed) == [.init(kind: .statesRemoved([makeExactState(.a4)], role: .joint),
                                                       transitionCount: preview.transitionCount,
                                                       sourceCount: 1)])
    }

    @Test
    func removingStates_generatesWithoutThem() throws {
        let template = try analyzeAddingTemplate(makeNamedStandardScoreWork("Tune", Fixtures.seedMelody))
        let removed = try template.removingStates([makeExactState(.a4)], from: .joint, name: "No A")

        #expect(try generatedNotes(from: template).contains("A♮4"))
        #expect(try !generatedNotes(from: removed).contains("A♮4"))
    }

    @Test
    func removingStates_narrowsAnAbsoluteVocabulary() throws {
        let work = makeNamedStandardScoreWork("Tune", [(0, 1, .c4), (1, 3, .a4), (4, 1, .e4), (5, 2, .c4)])
        let template = try analyzeAddingTemplate(work)
        let removed = try template.removingStates([makeExactState(.a4, 3), makeExactState(.c4, 2)], from: .joint, name: "No A")
        let vocabulary = try standardScoreVocabulary(of: removed)

        //
        // C4 stays, since the state at a duration of 1 still has it.
        //
        #expect(Set(vocabulary.pitches.keys) == [.c4, .e4])
        #expect(Set(vocabulary.durations.keys) == [scoreDuration(1)])
        #expect(try vocabulary.first == standardScoreVocabulary(of: template).first)
    }

    @Test
    func removingStates_ofOtherTypes_throws() throws {
        let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .e4]))
        let other = Template.State<WallTime, Pitch>(isRest: true, duration: nil, pitches: nil)

        #expect(throws: Template.Error.incompatibleOptions) {
            try template.removingStates([other], from: .joint, name: "Other")
        }
        #expect(throws: Template.Error.incompatibleOptions) {
            try template.removingStates([makeExactState(.c4)], from: .pitch, name: "Other")
        }
    }

    @Test
    func removingStates_relativeStates_keepTheVocabulary() throws {
        let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .a4, .g4]), states: .init(pitch: .interval, duration: .relative))
        let states = try #require(standardScoreModel(of: template).chains.chain(for: .joint)).states
        let removed = try template.removingStates([states[0]], from: .joint, name: "Fewer")

        #expect(try standardScoreVocabulary(of: removed) == standardScoreVocabulary(of: template))
    }

    @Test
    func removingStates_separatedTemplate_changesOneChain() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.seedMelody)
        let template = try analyzeAddingTemplate(work, states: .init(separatesPitchAndDuration: true))
        let removed = try template.removingStates([makeExactState(.a4).pitchHalf], from: .pitch, name: "No A")
        let decoded = try JSONDecoder().decode(Template.self, from: JSONEncoder().encode(removed))

        #expect(try standardScoreTransitions(of: removed, .duration) == standardScoreTransitions(of: template, .duration))
        #expect(try transitions(of: removed, .pitch).count < transitions(of: template, .pitch).count)
        #expect(try standardScoreVocabulary(of: removed).durations == standardScoreVocabulary(of: template).durations)
        #expect(try standardScoreVocabulary(of: removed).pitches[.a4] == nil)
        #expect(try derivations(of: decoded) == derivations(of: removed))
    }
}
