// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct TemplateAnyGenerationOptionsTests {
}

// MARK: -

extension TemplateAnyGenerationOptionsTests {
    @Test
    func codable() throws {
        let originals: [Template.AnyGenerationOptions] = [.absoluteScore(.init(order: 4)),
                                                          .absoluteWall(.init(order: 2)),
                                                          .keyboardScore(.init(length: .noteCount(12))),
                                                          .keyboardWall(.init(length: .noteCount(8))),
                                                          .standardScore(StandardScoreOptions(order: 3)),
                                                          .standardWall(.init(order: 5))]

        for original in originals {
            let data = try JSONEncoder().encode(original)
            let decoded = try JSONDecoder().decode(Template.AnyGenerationOptions.self,
                                                   from: data)

            #expect(decoded == original)
        }
    }

    @Test
    func hashable() {
        let options: Set<Template.AnyGenerationOptions> = [.standardScore(StandardScoreOptions()),
                                                           .standardScore(StandardScoreOptions()),
                                                           .standardWall(.init())]

        #expect(options.count == 2)
    }

    @Test
    func init_absolute() {
        #expect(Template.AnyGenerationOptions(Template.GenerationOptions<ScoreTime, Frequency>()) == .absoluteScore(.init()))
        #expect(Template.AnyGenerationOptions(Template.GenerationOptions<WallTime, Frequency>()) == .absoluteWall(.init()))
    }

    @Test
    func init_keyboard() {
        #expect(Template.AnyGenerationOptions(Template.GenerationOptions<ScoreTime, NoteNumber>()) == .keyboardScore(.init()))
        #expect(Template.AnyGenerationOptions(Template.GenerationOptions<WallTime, NoteNumber>()) == .keyboardWall(.init()))
    }

    @Test
    func init_standard() {
        #expect(Template.AnyGenerationOptions(StandardScoreOptions(order: 2)) == .standardScore(StandardScoreOptions(order: 2)))
        #expect(Template.AnyGenerationOptions(Template.GenerationOptions<WallTime, Pitch>()) == .standardWall(.init()))
    }

    @Test
    func otherTemplates_withoutTemplateMix_isEmpty() {
        #expect(Template.AnyGenerationOptions.standardScore(StandardScoreOptions()).otherTemplates.isEmpty)
    }

    @Test
    func otherTemplates_withTemplateMix() {
        let other = Template.OtherTemplate(templateID: TemplateID(), templateName: "Other")
        let options = Template.AnyGenerationOptions.standardScore(StandardScoreOptions(templateMix: .blend([.init(template: other,
                                                                                                                  weight: 0.5)])))

        #expect(options.otherTemplates == [other])
    }

    @Test
    func otherTemplates_withTemplateMix_everyCase() {
        let other = Template.OtherTemplate(templateID: TemplateID(), templateName: "Other")
        let options: [Template.AnyGenerationOptions] = [.absoluteScore(.init(templateMix: .blend([.init(template: other,
                                                                                                        weight: 0.5)]))),
                                                        .absoluteWall(.init(templateMix: .blend([.init(template: other,
                                                                                                       weight: 0.5)]))),
                                                        .keyboardScore(.init(templateMix: .blend([.init(template: other,
                                                                                                        weight: 0.5)]))),
                                                        .keyboardWall(.init(templateMix: .blend([.init(template: other,
                                                                                                       weight: 0.5)]))),
                                                        .standardScore(.init(templateMix: .blend([.init(template: other,
                                                                                                        weight: 0.5)]))),
                                                        .standardWall(.init(templateMix: .blend([.init(template: other,
                                                                                                       weight: 0.5)])))]

        for option in options {
            #expect(option.otherTemplates == [other])
        }
    }

    @Test
    func pitchNotation() {
        #expect(Template.AnyGenerationOptions.absoluteScore(.init()).pitchNotation == .absolute)
        #expect(Template.AnyGenerationOptions.absoluteWall(.init()).pitchNotation == .absolute)
        #expect(Template.AnyGenerationOptions.keyboardScore(.init()).pitchNotation == .keyboard)
        #expect(Template.AnyGenerationOptions.keyboardWall(.init()).pitchNotation == .keyboard)
        #expect(Template.AnyGenerationOptions.standardScore(.init()).pitchNotation == .standard)
        #expect(Template.AnyGenerationOptions.standardWall(.init()).pitchNotation == .standard)
    }

    @Test
    func timeBasis() {
        #expect(Template.AnyGenerationOptions.absoluteScore(.init()).timeBasis == .score)
        #expect(Template.AnyGenerationOptions.absoluteWall(.init()).timeBasis == .wall)
        #expect(Template.AnyGenerationOptions.keyboardScore(.init()).timeBasis == .score)
        #expect(Template.AnyGenerationOptions.keyboardWall(.init()).timeBasis == .wall)
        #expect(Template.AnyGenerationOptions.standardScore(.init()).timeBasis == .score)
        #expect(Template.AnyGenerationOptions.standardWall(.init()).timeBasis == .wall)
    }
}
