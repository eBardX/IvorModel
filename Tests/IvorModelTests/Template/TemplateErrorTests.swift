// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct TemplateErrorTests {
}

// MARK: -

extension TemplateErrorTests {
    @Test
    func category() {
        #expect(Template.Error.invalidLimit.category != nil)
    }

    @Test
    func message_incompatibleOptions() {
        #expect(Template.Error.incompatibleOptions.message == "Options must match the pitch notation and time basis")
    }

    @Test
    func message_incompatibleTemplates() {
        #expect(Template.Error.incompatibleTemplates.message.hasPrefix("Templates used together"))
    }

    @Test
    func message_invalidContrast() {
        #expect(Template.Error.invalidContrast.message == "Contrast must be positive (> 0)")
    }

    @Test
    func message_invalidLimit() {
        let msg = Template.Error.invalidLimit.message

        #expect(!msg.isEmpty)
    }

    @Test
    func message_invalidMaximumOrder() {
        let msg = Template.Error.invalidMaximumOrder.message

        #expect(!msg.isEmpty)
    }

    @Test
    func message_invalidMixing() {
        #expect(Template.Error.invalidMixing.message.hasPrefix("Blend weight must be between 0 and 1"))
    }

    @Test
    func message_invalidOrder() {
        let msg = Template.Error.invalidOrder(5).message

        #expect(msg.contains("5"))
    }

    @Test
    func message_invalidPhrase() {
        #expect(Template.Error.invalidPhrase.message == "A phrase to continue must have at least one note or rest")
    }

    @Test
    func message_invalidPruning() {
        #expect(Template.Error.invalidPruning.message.hasPrefix("Pruning must keep transitions"))
    }

    @Test
    func message_invalidStateRecipe() {
        #expect(Template.Error.invalidStateRecipe.message.hasPrefix("A template must learn pitches, durations or both"))
    }

    @Test
    func message_invalidTolerance() {
        #expect(Template.Error.invalidTolerance.message == "Tolerance must be positive (> 0)")
    }

    @Test
    func message_invalidVariants() {
        #expect(Template.Error.invalidVariants.message.hasPrefix("Variants must have rational, positive time factors"))
    }

    @Test
    func message_notFound() {
        let noteID = NoteID()
        let partID = PartID()
        let strandID = StrandID()

        #expect(Template.Error.noteNotFound(noteID).message.contains(noteID.stringValue))
        #expect(Template.Error.partNotFound(partID).message.contains(partID.stringValue))
        #expect(Template.Error.strandNotFound(strandID).message.contains(strandID.stringValue))
    }

    @Test
    func message_optionsNotShareable() {
        #expect(Template.Error.optionsNotShareable.message.hasPrefix("Parts generated together can’t share"))
    }

    @Test
    func message_source() {
        #expect(!Template.Error.sourceIsEmpty.message.isEmpty)
    }

    @Test
    func message_templateIsLocked() {
        #expect(!Template.Error.templateIsLocked.message.isEmpty)
    }

    @Test
    func message_templateNotFound() {
        let templateID = TemplateID()

        #expect(Template.Error.templateNotFound(templateID).message == "Template \(templateID) wasn’t found")
    }

    @Test
    func message_unsupportedVersion() {
        let msg = Template.Error.unsupportedVersion(99).message

        #expect(msg.contains("99"))
    }
}
