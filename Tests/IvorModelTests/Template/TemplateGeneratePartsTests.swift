// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct TemplateGeneratePartsTests {
}

// MARK: -

extension TemplateGeneratePartsTests {
    @Test
    func generateWork_addingATemplate_leavesTheOtherPartsAlone() throws {
        let (first, second) = try (makeBranchingTemplate(), makeInstrumentedTemplate("Second"))
        let single = try first.generateWork(name: "New", partName: "A", options: makePartOptions(), seed: 9)
        let two = try first.generateWork(name: "New", partName: "A", options: makePartOptions(), seed: 9, alongside: [(second, "B")])
        let three = try first.generateWork(name: "New", partName: "A", options: makePartOptions(), seed: 9, alongside: [(second, "B"), (first, "C")])

        #expect(partPitches(of: two)[0] == partPitches(of: single)[0])
        #expect(Array(partPitches(of: three).prefix(2)) == partPitches(of: two))

        //
        // The same template again doesn't double the first part.
        //
        #expect(partPitches(of: three)[2] != partPitches(of: three)[0])
        #expect((0..<3).map { three.partName(at: $0) } == ["A", "B", "C"])
        #expect(three.generation?.templates.map(\.templateID) == [first, second, first].map(\.templateID))
        #expect(three.generation?.seed == 9)
    }

    @Test
    func generateWork_noOthers_sharesNothing() throws {
        let template = try makeBranchingTemplate()
        let counted = Template.AnyGenerationOptions.standardScore(.init(length: .noteCount(5)))

        #expect(try template.generateWork(name: "", partName: "", options: counted, seed: 1, alongside: []).partCount == 1)
    }

    @Test
    func generateWork_partsPlayTheirOwnInstruments() throws {
        let (flute, oboe) = try (#require(Instrument(name: "Flute")), #require(Instrument(name: "Oboe")))
        let template = try makeInstrumentedTemplate("A", playing: flute)
        let others = try [(makeInstrumentedTemplate("B", playing: oboe), ""),
                          (makeInstrumentedTemplate("C", playing: flute), ""),
                          (makeInstrumentedTemplate("D", playing: oboe), "")]
        let work = try template.generateWork(name: "", partName: "", options: makePartOptions(), seed: 1, alongside: others)
        let parts = standardScoreParts(of: work)

        #expect(work.instruments.count == 2)
        #expect(work.defaultInstrument == flute)
        #expect(parts.map { work.instrument(in: $0, at: 0) } == [flute, oboe, flute, oboe])
        #expect(parts.map { $0.instrumentTable.isEmpty } == [true, false, true, false])
    }

    @Test
    func generateWork_refusesUnsuitableTemplates() throws {
        let template = try makeBranchingTemplate(maximumOrder: 2)
        let keyboard = try Template.analyzeNoteEvents(in: WorkGoldenFixture.keyboardScoreWork(), scope: .all, maximumOrder: 2, name: "")

        for (other, order) in try [(makeBranchingTemplate(maximumOrder: 1), 2), (keyboard, 1)] {
            #expect(throws: Template.Error.incompatibleTemplates) {
                try template.generateWork(name: "", partName: "", options: makePartOptions(order: order), seed: 1, alongside: [(other, "")])
            }
        }
    }

    @Test
    func generateWork_refusesWhatPartsCantShare() throws {
        typealias Options = Template.GenerationOptions<ScoreTime, Pitch>

        let template = try makeBranchingTemplate()
        let length = Options.Length.duration(4)

        let refused = [Options(length: .noteCount(4)),
                       Options(length: length, constraints: .init(pitchRange: .c4 ... .e4)),
                       Options(length: length, constraints: .init(allowedPitches: [.c4, .d4, .e4])),
                       Options(length: length, startPitch: .c4)]

        for options in refused {
            #expect(throws: Template.Error.optionsNotShareable) {
                try template.generateWork(name: "", partName: "", options: .standardScore(options), seed: 1, alongside: [(template, "")])
            }
        }

        #expect(!Template.Error.optionsNotShareable.message.isEmpty)
    }
}
