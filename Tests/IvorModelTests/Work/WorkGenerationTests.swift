// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import Testing

struct WorkGenerationTests {
}

// MARK: -

extension WorkGenerationTests {
    @Test
    func codable() throws {
        let original = Work.Generation(templates: [Template.OtherTemplate(templateID: TemplateID(), templateName: "Tune")],
                                       options: .standardScore(StandardScoreOptions(order: 2)),
                                       seed: 42)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Work.Generation.self,
                                               from: data)

        #expect(decoded == original)
    }

    @Test
    func decode_noTemplates_throws() throws {
        let original = Work.Generation(templates: [Template.OtherTemplate(templateID: TemplateID(), templateName: "Tune")],
                                       options: .standardScore(StandardScoreOptions()),
                                       seed: 1)
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(original)) as? [String: Any])

        object["templates"] = [Any]()

        let data = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.Generation.self,
                                     from: data)
        }
    }

    @Test
    func hashable() {
        let templateID = TemplateID()
        let options = Template.AnyGenerationOptions.standardScore(StandardScoreOptions())
        let templates = [Template.OtherTemplate(templateID: templateID, templateName: "A")]
        let generations: Set = [Work.Generation(templates: templates, options: options, seed: 1),
                                Work.Generation(templates: templates, options: options, seed: 1),
                                Work.Generation(templates: templates, options: options, seed: 2)]

        #expect(generations.count == 2)
    }

    @Test
    func inequality_differentOptions() {
        let templateID = TemplateID()

        #expect(Work.Generation(templates: [Template.OtherTemplate(templateID: templateID, templateName: "A")],
                                options: .standardScore(StandardScoreOptions(order: 1)),
                                seed: 1)
                != Work.Generation(templates: [Template.OtherTemplate(templateID: templateID, templateName: "A")],
                                   options: .standardScore(StandardScoreOptions(order: 2)),
                                   seed: 1))
    }

    @Test
    func init_storesValues() {
        let templateID = TemplateID()
        let options = Template.AnyGenerationOptions.standardScore(StandardScoreOptions())
        let generation = Work.Generation(templates: [Template.OtherTemplate(templateID: templateID, templateName: "Tune")],
                                         options: options,
                                         seed: 7)

        #expect(generation.options == options)
        #expect(generation.seed == 7)
        #expect(generation.templates.map(\.templateID) == [templateID])
        #expect(generation.templates.map(\.templateName) == ["Tune"])
    }
}
