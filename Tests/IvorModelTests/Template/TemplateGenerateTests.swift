// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

struct TemplateGenerateTests {
}

// MARK: -

extension TemplateGenerateTests {
    @Test
    func generateWork_everyContentKind_keepsTheTemplatesNotationAndBasis() throws {
        let works = try [WorkGoldenFixture.absoluteBeatWork(),
                         WorkGoldenFixture.absoluteWallWork(),
                         WorkGoldenFixture.keyboardBeatWork(),
                         WorkGoldenFixture.keyboardWallWork(),
                         WorkGoldenFixture.standardBeatWork(),
                         WorkGoldenFixture.standardWallWork()]

        for work in works {
            let template = try Template.analyzeNoteEvents(in: work,
                                                          scope: .all,
                                                          maximumOrder: 1,
                                                          name: "Golden")
            let generated = try template.generateWork(name: "New",
                                                      partName: "Melody",
                                                      order: 1,
                                                      limit: 4)

            #expect(generated.pitchNotation == work.pitchNotation)
            #expect(generated.timeBasis == work.timeBasis)
            #expect(generated.partCount == 1)
            #expect(generated.partName(at: 0) == "Melody")
        }
    }

    @Test
    func generateWork_invalidLimit() throws {
        let mc = try #require(MarkovChain<Template.State<BeatTime, Pitch>>())
        let tmpl = Template(name: "Test", content: .standardBeat(Template.Model(chains: .joint(mc))))

        #expect(throws: Template.Error.self) {
            try tmpl.generateWork(name: "Generated",
                                  partName: "Part",
                                  order: 1,
                                  limit: 0)
        }
    }

    @Test
    func generateWork_invalidOrder() throws {
        let mc = try #require(MarkovChain<Template.State<BeatTime, Pitch>>(maximumOrder: 1))
        let tmpl = Template(name: "Test", content: .standardBeat(Template.Model(chains: .joint(mc))))

        #expect(throws: Template.Error.self) {
            try tmpl.generateWork(name: "Generated",
                                  partName: "Part",
                                  order: 5,
                                  limit: 4)
        }
    }

    @Test
    func generateWork_makesOnePartWithOneUnnamedStrand() throws {
        let work = TemplateSourceFixture.work()
        let template = try Template.analyzeNoteEvents(in: work,
                                                      scope: Work.Scope(parts: [TemplateSourceFixture.pianoID(work)]),
                                                      maximumOrder: 1,
                                                      name: "Piano")
        let generated = try template.generateWork(name: "New", partName: "Melody", order: 1, limit: 4)
        let part = try #require(generated.part(generated.partIDs[0], as: Part<BeatTime, Pitch>.self))

        #expect(generated.partCount == 1)
        #expect(part.strands.count == 1)
        #expect(part.strands[0].name.isEmpty)
        #expect(part.strands[0].dynamicMap == nil)
    }

    @Test(arguments: [Template.MorphCurve.cosine, .linear, .logistic(steepness: 6), .power(2)])
    func generateWork_morph_everyCurveEndsInOtherTemplate(curve: Template.MorphCurve) throws {
        let cs = try analyzeMixTemplate(makeOneBeatWork(Array(repeating: .c4, count: 6)))
        let ds = try analyzeMixTemplate(makeOneBeatWork(Array(repeating: .d4, count: 6)))
        let options = StandardBeatOptions(length: .noteCount(30),
                                          stopsAtEnd: false,
                                          backsOff: true,
                                          templateMix: .morph(to: .init(ds), over: 10, curve: curve))

        let pitches = try standardBeatPitches(of: cs.generateWork(name: "G",
                                                                  partName: "Part",
                                                                  options: .standardBeat(options),
                                                                  seed: 5,
                                                                  mixingWith: [ds]))

        #expect(pitches.count == 30)
        #expect(pitches.first == .c4)
        #expect(pitches.suffix(10).allSatisfy { $0 == .d4 })
    }

    @Test
    func generateWork_order1_noRepeatedStates_reproducesSource() throws {
        // Overlapping notes, a chord with staggered releases, and leading and
        // inner rests. No state repeats, so the order-1 chain is deterministic.
        let source = makeNoteTableSB([(0.5, 1, .a4),
                                      (1, 1, .cSharp5),
                                      (3, 3, .e5),
                                      (3, 1, .g5),
                                      (3, 2, .b5)])
        let mc = try #require(MarkovChain<Template.State<BeatTime, Pitch>>(maximumOrder: 1))

        mc.analyzer().analyze(sequence: makeExactStates(source.extractNoteEvents()))

        let tmpl = Template(name: "Test", content: .standardBeat(Template.Model(chains: .joint(mc))))
        let work = try tmpl.generateWork(name: "Generated",
                                         partName: "Part",
                                         order: 1,
                                         limit: 100)

        guard case let .standardBeat(parts, _, _, _) = work.content.cases
        else { Issue.record("Unexpected content"); return }

        let generated = try #require(parts.first).strands[0].noteTable

        #expect(makeNoteTriplesSB(generated) == makeNoteTriplesSB(source))
    }

    @Test
    func generateWork_success() throws {
        let mc = try #require(MarkovChain<Template.State<BeatTime, Pitch>>(maximumOrder: 1))
        let event = NoteEvent<BeatTime, Pitch>(tiedPitches: [NoteEvent<BeatTime, Pitch>.TiedPitch(pitch: .c4)],
                                               duration: 1)

        mc.analyzer().analyze(sequence: makeExactStates([event, event]))

        let tmpl = Template(name: "Test", content: .standardBeat(Template.Model(chains: .joint(mc))))

        let work = try tmpl.generateWork(name: "Generated",
                                         partName: "Melody",
                                         order: 1,
                                         limit: 4)

        #expect(work.name == "Generated")
        #expect(work.partName(at: 0) == "Melody")
        #expect(work.pitchNotation == .standard)
        #expect(work.timeBasis == .beat)
        #expect(work.partCount == 1)
    }
}
