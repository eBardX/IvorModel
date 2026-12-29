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
    //
    // What a seed generates mustn't change when analysis or generation is reworked: a saved work's
    // recipe and seed should give the same notes again.
    //
    @Test
    func generateWork_aSeedAlwaysGivesTheSameNotes() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.seedMelody)
        let separated = Template.AnalysisOptions.StateRecipe(pitch: .interval,
                                                             duration: .absolute,
                                                             separatesPitchAndDuration: true)
        let inverts = Template.AnalysisOptions.Variants(inverts: true)

        let exact = """
        C♮4 0–1, E♮4 1–2, G♮4 2–4, C♮4 4–5, E♮4 5–6, C♮4 6–7, \
        E♮4 7–8, A♮4 8–9, G♮4 9–10, C♮4 10–11, G♮4 11–13, E♮4 13–14
        """
        let intervals = """
        C♮4 0–1, E♮4 1–2, G♮4 2–3, C♮4 3–4, E♮4 4–6, A♮4 6–7, \
        G♮4 7–8, C♮4 8–10, G♮4 10–11, E♮4 11–12, C♮4 12–14, E♮4 14–15
        """
        let pooled = """
        C♮4 0–1, E♮4 1–2, G♮4 2–4, C♮4 4–5, E♮4 5–6, C♮4 6–7, \
        E♮4 7–8, G♮4 8–10, C♮4 10–11, E♮4 11–12, G♮4 12–14, C♮4 14–15
        """

        #expect(try generatedNotes(from: analyzeAddingTemplate(work)) == exact)
        #expect(try generatedNotes(from: analyzeAddingTemplate(work, states: separated)) == intervals)
        #expect(try generatedNotes(from: analyzeAddingTemplate(work, variants: inverts)) == exact)

        let added = try analyzeAddingTemplate(work).adding(.all,
                                                           of: makeNamedStandardScoreWork("Other", Fixtures.threeNoteMelody),
                                                           name: "Added")

        #expect(try generatedNotes(from: added) == pooled)
    }

    @Test
    func generateWork_everyContentKind_keepsTheTemplatesNotationAndBasis() throws {
        let works = try [WorkGoldenFixture.absoluteScoreWork(),
                         WorkGoldenFixture.absoluteWallWork(),
                         WorkGoldenFixture.keyboardScoreWork(),
                         WorkGoldenFixture.keyboardWallWork(),
                         WorkGoldenFixture.standardScoreWork(),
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
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))

        #expect(throws: Template.Error.self) {
            try tmpl.generateWork(name: "Generated",
                                  partName: "Part",
                                  order: 1,
                                  limit: 0)
        }
    }

    @Test
    func generateWork_invalidOrder() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>(maximumOrder: 1))
        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))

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
        let part = try #require(generated.part(generated.partIDs[0], as: Part<ScoreTime, Pitch>.self))

        #expect(generated.partCount == 1)
        #expect(part.strands.count == 1)
        #expect(part.strands[0].name.isEmpty)
        #expect(part.strands[0].dynamicMap == nil)
    }

    @Test(arguments: [Template.MorphCurve.cosine, .linear, .logistic(steepness: 6), .power(2)])
    func generateWork_morph_everyCurveEndsInOtherTemplate(curve: Template.MorphCurve) throws {
        let cs = try analyzeMixTemplate(makeOneBeatWork(Array(repeating: .c4, count: 6)))
        let ds = try analyzeMixTemplate(makeOneBeatWork(Array(repeating: .d4, count: 6)))
        let options = StandardScoreOptions(length: .noteCount(30),
                                           stopsAtEnd: false,
                                           backsOff: true,
                                           templateMix: .morph(to: .init(ds), over: 10, curve: curve))

        let pitches = try standardScorePitches(of: cs.generateWork(name: "G",
                                                                   partName: "Part",
                                                                   options: .standardScore(options),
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
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>(maximumOrder: 1))

        mc.analyzer().analyze(sequence: makeExactStates(source.extractNoteEvents()))

        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))
        let work = try tmpl.generateWork(name: "Generated",
                                         partName: "Part",
                                         order: 1,
                                         limit: 100)

        guard case let .standardScore(parts, _, _, _) = work.content.cases
        else { Issue.record("Unexpected content"); return }

        let generated = try #require(parts.first).strands[0].noteTable

        #expect(makeNoteTriplesSB(generated) == makeNoteTriplesSB(source))
    }

    @Test
    func generateWork_success() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>(maximumOrder: 1))
        let event = NoteEvent<ScoreTime, Pitch>(tiedPitches: [NoteEvent<ScoreTime, Pitch>.TiedPitch(pitch: .c4)],
                                                duration: 1)

        mc.analyzer().analyze(sequence: makeExactStates([event, event]))

        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))

        let work = try tmpl.generateWork(name: "Generated",
                                         partName: "Melody",
                                         order: 1,
                                         limit: 4)

        #expect(work.name == "Generated")
        #expect(work.partName(at: 0) == "Melody")
        #expect(work.pitchNotation == .standard)
        #expect(work.timeBasis == .score)
        #expect(work.partCount == 1)
    }
}
