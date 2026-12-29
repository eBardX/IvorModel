// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct TemplateContentTransformedTests {
}

// MARK: -

extension TemplateContentTransformedTests {
    @Test
    func transformed_everyContentKind_transformsItsModel() throws {
        let works = try [WorkGoldenFixture.absoluteScoreWork(),
                         WorkGoldenFixture.absoluteWallWork(),
                         WorkGoldenFixture.keyboardScoreWork(),
                         WorkGoldenFixture.keyboardWallWork(),
                         WorkGoldenFixture.standardScoreWork(),
                         WorkGoldenFixture.standardWallWork()]

        for work in works {
            let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")
            let content = try template.content.transformed(by: DerivationAdder())

            #expect(content.pitchNotation == work.pitchNotation)
            #expect(content.timeBasis == work.timeBasis)
            #expect(template.accept(DerivationCountVisitor()) == 0)
            #expect(Template(name: "New", content: content).accept(DerivationCountVisitor()) == 1)
        }
    }

    @Test
    func transformed_failure_isThrown() throws {
        let content = try makeBranchingTemplate().content

        #expect(throws: Template.Error.invalidPruning) {
            try content.transformed(by: DerivationAdder(error: .invalidPruning))
        }
    }
}
