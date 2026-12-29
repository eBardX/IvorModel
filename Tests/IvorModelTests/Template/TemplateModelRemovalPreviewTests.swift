// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct TemplateModelRemovalPreviewTests {
}

// MARK: -

extension TemplateModelRemovalPreviewTests {
    @Test
    func removalPreview_cascades() throws {
        //
        // C E G A, once: without A, G leads nowhere, so neither does E, nor C.
        //
        let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4, .a4]))
        let preview = try #require(standardScoreModel(of: template).removalPreview(of: [makeExactState(.a4)], from: .joint))

        #expect(preview.strandedStates == [makeExactState(.c4), makeExactState(.e4), makeExactState(.g4)])
        #expect(preview.canStart)
    }

    @Test
    func removalPreview_endAndLoopsAreWaysOn() throws {
        //
        // G still leads to itself, and E to the end.
        //
        let template = try analyzeAddingTemplate(makeMelodyWork([.g4, .g4, .a4, .e4]))
        let preview = try #require(standardScoreModel(of: template).removalPreview(of: [makeExactState(.a4)], from: .joint))

        #expect(preview.strandedStates.isEmpty)
    }

    @Test
    func removalPreview_equality() throws {
        let model = try standardScoreModel(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4])))
        let preview = try #require(model.removalPreview(of: [makeExactState(.g4)], from: .joint))

        #expect(preview == model.removalPreview(of: [makeExactState(.g4)], from: .joint))
        #expect(preview != model.removalPreview(of: [makeExactState(.c4)], from: .joint))
    }

    @Test
    func removalPreview_firstState_cannotStart() throws {
        let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4]))
        let model = try standardScoreModel(of: template)

        #expect(model.removalPreview(of: [makeExactState(.c4)], from: .joint)?.canStart == false)
        #expect(model.removalPreview(of: [makeExactState(.e4)], from: .joint)?.canStart == true)
        #expect(model.removalPreview(of: [makeExactState(.c4)], from: .pitch) == nil)
    }

    @Test
    func removalPreview_unknownState_removesNothing() throws {
        let model = try standardScoreModel(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4])))
        let preview = try #require(model.removalPreview(of: [makeExactState(.b4)], from: .joint))

        #expect(preview.canStart)
        #expect(preview.strandedStates.isEmpty)
        #expect(preview.transitionCount == 0)
    }
}
