// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

// swiftlint:disable file_length

struct TemplateAnalyzeTests {
}

// MARK: -

extension TemplateAnalyzeTests {
    @Test
    func adding_appendsTheNewSourcesStrands() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, leftHand) = TemplateSourceFixture.hands(work)
        let template = try Template.analyzeNoteEvents(in: work,
                                                      scope: Work.Scope(strands: [rightHand]),
                                                      maximumOrder: 1,
                                                      name: "RH")
        let added = try template.adding(Work.Scope(strands: [leftHand]), of: work, name: "Both")

        #expect(added.sources.map { $0.strands.map(\.strandID) } == [[rightHand], [leftHand]])
        #expect(try TemplateSourceFixture.pitches(of: added) == [.c3, .e4, .g4])
    }

    @Test
    func adding_everyContentKind_recordsBothSources() throws {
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
                                                          name: "Once")
            let added = try template.adding(.all, of: work, name: "Twice")

            #expect(added.sources.count == 2)
            #expect(added.pitchNotation == work.pitchNotation)
            #expect(added.timeBasis == work.timeBasis)
        }
    }

    @Test
    func adding_incompatibleWork_throws() throws {
        let template = try analyzeAddingTemplate(makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody))
        var noteTable = NoteTable<ScoreTime, NoteNumber>()

        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: 0, duration: 1, pitch: NoteNumber(uintValue: 60)!)

        let keyboard = Work(content: .keyboardScore([Part(name: "Piano", noteTable: noteTable)], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Template.Error.incompatibleOptions) {
            try template.adding(.all, of: keyboard, name: "Mixed")
        }
    }

    @Test
    func adding_itself_doublesEveryTransition() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let template = try analyzeAddingTemplate(work)
        let added = try template.adding(.all, of: work, name: "Twice")

        #expect(try standardScoreTransitions(of: added, .joint) == standardScoreTransitions(of: template, .joint).mapValues { $0 * 2 })
        #expect(try beginCount(of: added, .joint) == 2)
    }

    @Test
    func adding_keepsOriginalAndRecordsSources() throws {
        let tune = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let other = makeNamedStandardScoreWork("Other", [(0, 2, .a4), (2, 1, .b4)])
        let template = try analyzeAddingTemplate(tune)
        let added = try template.adding(.all, of: other, name: " Both\n Tunes ")

        #expect(added.templateID != template.templateID)
        #expect(added.name == "Both Tunes")
        #expect(added.analysisOptions == template.analysisOptions)
        #expect(template.sources.map(\.workName) == ["Tune"])
        #expect(added.sources.map(\.workName) == ["Tune", "Other"])
        #expect(added.sources.map(\.partName) == ["Piano", "Piano"])
        #expect(added.sources.last?.workID == other.workID)
        #expect(try beginCount(of: template, .joint) == 1)
    }

    @Test
    func adding_lockedTemplate_isAllowed() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        var template = try analyzeAddingTemplate(work)

        template.isLocked = true

        #expect(try template.adding(.all, of: work, name: "Twice").isLocked == false)
    }

    @Test
    func adding_missingPart_throws() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let template = try analyzeAddingTemplate(work)
        let partID = PartID()

        #expect(throws: Template.Error.partNotFound(partID)) {
            try template.adding(Work.Scope(parts: [partID]), of: work, name: "Missing")
        }
    }

    @Test
    func adding_separatedTemplate_mergesBothChains() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let template = try analyzeAddingTemplate(work,
                                                 states: .init(separatesPitchAndDuration: true))
        let added = try template.adding(.all, of: work, name: "Twice")

        #expect(added.chainRoles == [.duration, .pitch])
        #expect(try beginCount(of: added, .duration) == 2)
        #expect(try beginCount(of: added, .pitch) == 2)
    }

    @Test
    func adding_vocabulary_isSummedAndStartsFromOriginal() throws {
        let tune = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let other = makeNamedStandardScoreWork("Other", [(0, 2, .a4), (2, 1, .c4)])
        let added = try analyzeAddingTemplate(tune).adding(.all, of: other, name: "Both")
        let vocabulary = try standardScoreVocabulary(of: added)

        #expect(vocabulary.pitches[.c4] == 2)
        #expect(vocabulary.pitches[.a4] == 1)
        #expect(vocabulary.durations[1] == 3)
        #expect(vocabulary.first?.tiedPitches.map(\.pitch) == [.c4])
    }

    @Test
    func adding_withVariants_addsSummaries() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let template = try analyzeAddingTemplate(work,
                                                 variants: .init(retrogrades: true))
        let added = try template.adding(.all, of: work, name: "Twice")

        #expect(template.analysisSummary.sequenceCount == 2)
        #expect(added.analysisSummary.sequenceCount == 4)
        #expect(try beginCount(of: added, .joint) == 4)
    }

    @Test
    func analyze_ignoresOrnamentation() throws {
        let pitches: [Pitch] = [.c4, .d4, .e4, .c4, .d4, .e4]
        let plain = makeOneBeatWork(pitches)
        var ornamented = makeOneBeatWork(pitches)

        try ornamented.modifyPart(ornamented.partIDs[0], as: Part<ScoreTime, Pitch>.self) { part in
            for note in part.strands[0].noteTable {
                _ = try? part.strands[0].noteTable.updateOrnamentation(noteID: note.noteID,
                                                                       ornamentation: .init(graceBefore: try? graceFigure([.g4])))
            }
        }

        let options = Template.GenerationOptions<ScoreTime, Pitch>(order: 1,
                                                                   length: .noteCount(12))
        let fromPlain = try analyzeMixTemplate(plain).generateWork(name: "G", partName: "Part", options: options, seed: 7)
        let fromOrnamented = try analyzeMixTemplate(ornamented).generateWork(name: "G", partName: "Part", options: options, seed: 7)

        guard case let .standardScore(parts, _, _, _) = fromOrnamented.content.cases
        else { Issue.record("Expected standard score content"); return }

        #expect(try standardScorePitches(of: fromPlain) == standardScorePitches(of: fromOrnamented))
        #expect(parts.allSatisfy { !$0.strands[0].noteTable.hasOrnamentation })
    }

    @Test
    func analyzeNoteEvents_everyContentKind_keepsTheWorksNotationAndBasis() throws {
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

            #expect(template.pitchNotation == work.pitchNotation)
            #expect(template.timeBasis == work.timeBasis)
        }
    }

    @Test
    func analyzeNoteEvents_gridTimingOnWallWork_throws() throws {
        let work = try WorkGoldenFixture.standardWallWork()
        let options = Template.AnalysisOptions(maximumOrder: 1, timing: .grid(factors: [4]))

        #expect(throws: Template.Error.incompatibleOptions) {
            try Template.analyzeNoteEvents(in: work, scope: .all, options: options, name: "Grid")
        }
    }

    @Test
    func analyzeNoteEvents_invalidMaximumOrder() {
        var noteTable = NoteTable<ScoreTime, Pitch>()

        noteTable.insert(attack: 0, duration: 1, pitch: .c4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: noteTable)
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Template.Error.self) {
            try Template.analyzeNoteEvents(in: work,
                                           scope: .all,
                                           maximumOrder: 0,
                                           name: "Test")
        }
    }

    @Test
    func analyzeNoteEvents_noteSelectionLearnsOnlyThoseNotes() throws {
        let work = TemplateSourceFixture.work()
        let piano = TemplateSourceFixture.piano(work)
        let g4 = try #require(piano.strands[0].noteTable.last?.noteID)
        let c3 = try #require(piano.strands[1].noteTable.first?.noteID)
        let template = try Template.analyzeNoteEvents(in: work,
                                                      scope: Work.Scope(notes: [g4, c3]),
                                                      maximumOrder: 1,
                                                      name: "Some")
        let source = try #require(template.sources.first)

        #expect(try TemplateSourceFixture.pitches(of: template) == [.c3, .g4])
        #expect(source.isNoteSelection)
        #expect(source.strands.map(\.strandID) == piano.strandIDs)
    }

    @Test
    func analyzeNoteEvents_oneStrandOfTwoLearnsOnlyThatStrand() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, _) = TemplateSourceFixture.hands(work)
        let template = try Template.analyzeNoteEvents(in: work,
                                                      scope: Work.Scope(strands: [rightHand]),
                                                      maximumOrder: 1,
                                                      name: "RH")
        let source = try #require(template.sources.first)

        #expect(try TemplateSourceFixture.pitches(of: template) == [.e4, .g4])
        #expect(source.partID == TemplateSourceFixture.pianoID(work))
        #expect(source.strands == [Template.SourceStrand(strandID: rightHand, name: "RH")])
        #expect(!source.isNoteSelection)
    }

    @Test
    func analyzeNoteEvents_partNotFound() {
        let part = Part<ScoreTime, Pitch>(name: "Piano")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let partID = PartID()

        #expect(throws: Template.Error.partNotFound(partID)) {
            try Template.analyzeNoteEvents(in: work,
                                           scope: Work.Scope(parts: [partID]),
                                           maximumOrder: 1,
                                           name: "Test")
        }
    }

    @Test
    func analyzeNoteEvents_refusedScopes() throws {
        let work = TemplateSourceFixture.work()
        let noteID = NoteID()
        let strandID = StrandID()

        let analyze = { (scope: Work.Scope) throws(Template.Error) in
            _ = try Template.analyzeNoteEvents(in: work, scope: scope, maximumOrder: 1, name: "T")
        }

        #expect(throws: Template.Error.sourceIsEmpty) { try analyze(Work.Scope(parts: [])) }
        #expect(throws: Template.Error.strandNotFound(strandID)) { try analyze(Work.Scope(strands: [strandID])) }
        #expect(throws: Template.Error.noteNotFound(noteID)) { try analyze(Work.Scope(notes: [noteID])) }
    }

    @Test
    func analyzeNoteEvents_severalParts_everyContentKind() throws {
        let works = try [WorkGoldenFixture.absoluteScoreWork(),
                         WorkGoldenFixture.absoluteWallWork(),
                         WorkGoldenFixture.keyboardScoreWork(),
                         WorkGoldenFixture.keyboardWallWork(),
                         WorkGoldenFixture.standardScoreWork(),
                         WorkGoldenFixture.standardWallWork()]

        for work in works {
            var work = work
            let copyID = try work.duplicatePart(work.partIDs[0])
            let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Pool")

            #expect(template.sources.map(\.partID) == work.partIDs)
            #expect(copyID == work.partIDs[1])
            #expect(template.analysisSummary.sequenceCount == 2)
            #expect(try Template.sequenceCount(in: work, scope: .all, options: template.analysisOptions) == 2)
        }
    }

    @Test
    func analyzeNoteEvents_severalParts_groupsTheirDurationsTogether() throws {
        let short = scoreDuration(1)
        let middle = scoreDuration(Number(27) / Number(25))
        let long = scoreDuration(Number(29) / Number(25))
        let work = makePoolWork([[short, middle], [middle, long]])
        let options = Template.AnalysisOptions(maximumOrder: 1, durations: .proportional(0.1))
        let pooled = try Template.analyzeNoteEvents(in: work, scope: .all, options: options, name: "Pool")
        let added = try Template.analyzeNoteEvents(in: work,
                                                   scope: Work.Scope(parts: [work.partIDs[0]]),
                                                   options: options,
                                                   name: "A")
            .adding(Work.Scope(parts: [work.partIDs[1]]), of: work, name: "Both")

        //
        // Alone, each part's two durations are one group. Together, the middle one is the commonest
        // of the first group, and the long one is too long for it.
        //
        #expect(try Set(standardScoreVocabulary(of: added).durations.keys) == [short, middle])
        #expect(try Set(standardScoreVocabulary(of: pooled).durations.keys) == [middle, long])
    }

    //
    // The oracle for pooling: without a duration tolerance, it's the same as adding part by part.
    //
    @Test
    func analyzeNoteEvents_severalParts_sameAsAddingThem() throws {
        let work = TemplateSourceFixture.work()
        let options = Template.AnalysisOptions(maximumOrder: 2,
                                               variants: Template.AnalysisOptions.Variants(inverts: true, retrogrades: true))
        let pooled = try Template.analyzeNoteEvents(in: work, scope: .all, options: options, name: "Pool")
        let added = try Template.analyzeNoteEvents(in: work,
                                                   scope: Work.Scope(parts: [work.partIDs[0]]),
                                                   options: options,
                                                   name: "Piano")
            .adding(Work.Scope(parts: [work.partIDs[1]]), of: work, name: "Both")

        #expect(try standardScoreTransitions(of: pooled, .joint) == standardScoreTransitions(of: added, .joint))
        #expect(try standardScoreVocabulary(of: pooled) == standardScoreVocabulary(of: added))
        #expect(pooled.sources == added.sources)
        #expect(pooled.sourceContext == added.sourceContext)
        #expect(pooled.analysisSummary == added.analysisSummary)
        #expect(pooled.analysisSummary.mergedCount > 0)
    }

    @Test
    func analyzeNoteEvents_startingPart_givesTheFirstEventAndSetting() throws {
        let work = TemplateSourceFixture.work()
        let (pianoID, fluteID) = (work.partIDs[0], work.partIDs[1])
        let options = Template.AnalysisOptions(maximumOrder: 1)
        let pooled = try Template.analyzeNoteEvents(in: work, scope: .all, startingWith: fluteID, options: options, name: "Pool")
        let flute = try Template.analyzeNoteEvents(in: work, scope: Work.Scope(parts: [fluteID]), options: options, name: "Flute")

        #expect(pooled.sources.map(\.partID) == [fluteID, pianoID])
        #expect(pooled.sourceContext == flute.sourceContext)
        #expect(try standardScoreVocabulary(of: pooled).first == standardScoreVocabulary(of: flute).first)
    }

    @Test
    func analyzeNoteEvents_success() throws {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        let part = Part<ScoreTime, Pitch>(name: "Piano", noteTable: table)
        let work = Work(name: "My Work", content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        let tmpl = try Template.analyzeNoteEvents(in: work,
                                                  scope: .all,
                                                  maximumOrder: 1,
                                                  name: "  Left\n Hand ")

        #expect(tmpl.name == "Left Hand")
        #expect(tmpl.pitchNotation == .standard)
        #expect(tmpl.timeBasis == .score)
        #expect(tmpl.maximumOrder == 1)
    }

    @Test
    func analyzeNoteEvents_twoStrandsAnalyzeAsOneMergedStrand() throws {
        let work = TemplateSourceFixture.work()
        let stranded = try Template.analyzeNoteEvents(in: work,
                                                      scope: Work.Scope(parts: [TemplateSourceFixture.pianoID(work)]),
                                                      maximumOrder: 1,
                                                      name: "Piano")
        let merged = try Template.analyzeNoteEvents(in: makeStandardScoreWork([(0, 1, .e4), (1, 2, .c3), (3, 1, .g4)]),
                                                    scope: .all,
                                                    maximumOrder: 1,
                                                    name: "Piano")

        #expect(try jointNoteEvents(of: stranded) == jointNoteEvents(of: merged))
        #expect(try TemplateSourceFixture.pitches(of: stranded) == [.c3, .e4, .g4])
    }

    @Test
    func analyzeNoteEvents_unisonParts_countTwice() throws {
        let work = makePoolWork([[scoreDuration(1), scoreDuration(2)], [scoreDuration(1), scoreDuration(2)]])
        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Pool")

        #expect(try beginCount(of: template, .joint) == 2)
        #expect(template.analysisSummary.mergedCount == 0)
    }

    @Test
    func analyzeNoteEvents_wholePartRecordsEveryStrandInScoreOrder() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, leftHand) = TemplateSourceFixture.hands(work)
        let template = try Template.analyzeNoteEvents(in: work,
                                                      scope: Work.Scope(strands: [leftHand, rightHand]),
                                                      maximumOrder: 1,
                                                      name: "Piano")
        let source = try #require(template.sources.first)

        #expect(source.partName == "Piano")
        #expect(source.strands.map(\.strandID) == [rightHand, leftHand])
        #expect(source.strands.map(\.name) == ["RH", "LH"])
        #expect(!source.isNoteSelection)
    }

    @Test
    func sequenceCount_everyContentKind_countsOneSequencePerVariant() throws {
        let works = try [WorkGoldenFixture.absoluteScoreWork(),
                         WorkGoldenFixture.absoluteWallWork(),
                         WorkGoldenFixture.keyboardScoreWork(),
                         WorkGoldenFixture.keyboardWallWork(),
                         WorkGoldenFixture.standardScoreWork(),
                         WorkGoldenFixture.standardWallWork()]
        let options = Template.AnalysisOptions(maximumOrder: 1)

        for work in works {
            #expect(try Template.sequenceCount(in: work, scope: .all, options: options) == 1)
        }
    }

    @Test
    func sequenceCount_everyContentKind_countsTransposedVariants() throws {
        let interval = Template.AnalysisOptions.Transposition.interval(DirectedInterval(interval: .major2,
                                                                                        direction: .ascending))
        let noteDistance = Template.AnalysisOptions.Transposition.noteDistance(DirectedInterval(interval: 2,
                                                                                                direction: .ascending))
        let ratio = Template.AnalysisOptions.Transposition.ratio(DirectedInterval(interval: Ratio(cents: 100),
                                                                                  direction: .ascending))
        let cases = try [(WorkGoldenFixture.absoluteScoreWork(), ratio),
                         (WorkGoldenFixture.absoluteWallWork(), ratio),
                         (WorkGoldenFixture.keyboardScoreWork(), noteDistance),
                         (WorkGoldenFixture.keyboardWallWork(), noteDistance),
                         (WorkGoldenFixture.standardScoreWork(), interval),
                         (WorkGoldenFixture.standardWallWork(), interval)]

        for (work, transposition) in cases {
            let options = Template.AnalysisOptions(maximumOrder: 1,
                                                   variants: Template.AnalysisOptions.Variants(transpositions: [transposition]))

            #expect(try Template.sequenceCount(in: work, scope: .all, options: options) == 2)
            #expect(try Template.analyzeNoteEvents(in: work, scope: .all, options: options, name: "Variants").analysisSummary.skippedVariants.isEmpty)
        }
    }

    @Test
    func sequenceCount_noRestSplitOnWallWork_keepsLongRests() throws {
        let work = makeC4WallWork([(0, 500), (2_000, 500)])

        #expect(try Template.sequenceCount(in: work,
                                           scope: .all,
                                           options: Template.AnalysisOptions(maximumOrder: 1)) == 1)
    }

    @Test
    func sequenceCount_ratioTransposition_addsAVariantOfAnAbsoluteWork() throws {
        let work = try WorkGoldenFixture.absoluteScoreWork()
        let transposition = Template.AnalysisOptions.Transposition.ratio(DirectedInterval(interval: Ratio(cents: 100),
                                                                                          direction: .ascending))
        let options = Template.AnalysisOptions(maximumOrder: 1,
                                               variants: Template.AnalysisOptions.Variants(transpositions: [transposition]))

        #expect(try Template.sequenceCount(in: work, scope: .all, options: options) == 2)
    }

    @Test
    func sequenceCount_restsAreWhereNoChosenStrandSounds() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, _) = TemplateSourceFixture.hands(work)
        let options = Template.AnalysisOptions(maximumOrder: 1, restSplit: .score(scoreDuration(1)))

        //
        // The right hand rests from 1 to 3, while the left hand plays.
        //
        #expect(try Template.sequenceCount(in: work, scope: Work.Scope(parts: [TemplateSourceFixture.pianoID(work)]), options: options) == 1)
        #expect(try Template.sequenceCount(in: work, scope: Work.Scope(strands: [rightHand]), options: options) == 2)
    }

    @Test
    func sequenceCount_scoreRestSplitOnWallWork_throws() {
        let work = makeC4WallWork([(0, 500), (2_000, 500)])
        let options = Template.AnalysisOptions(maximumOrder: 1, restSplit: .score(scoreDuration(1)))

        #expect(throws: Template.Error.incompatibleOptions) {
            try Template.sequenceCount(in: work, scope: .all, options: options)
        }
    }

    @Test
    func sequenceCount_wallRestSplit_splitsAtLongRests() throws {
        let work = makeC4WallWork([(0, 500), (2_000, 500)])

        #expect(try Template.sequenceCount(in: work,
                                           scope: .all,
                                           options: Template.AnalysisOptions(maximumOrder: 1,
                                                                             restSplit: .wall(wallDuration(1_000)))) == 2)
        #expect(try Template.sequenceCount(in: work,
                                           scope: .all,
                                           options: Template.AnalysisOptions(maximumOrder: 1,
                                                                             restSplit: .wall(wallDuration(2_000)))) == 1)
    }

    @Test
    func sourceContext_readsThroughTheLeadingStrandsOwnTables() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, leftHand) = TemplateSourceFixture.hands(work)
        let pianoID = TemplateSourceFixture.pianoID(work)

        let dynamic = { (scope: Work.Scope) throws -> Dynamic in
            try Template.analyzeNoteEvents(in: work, scope: scope, maximumOrder: 1, name: "T").sourceContext.dynamic
        }

        //
        // The right hand attacks first, at 0, and has no dynamic map of its own; the left hand,
        // alone, reads its own.
        //
        #expect(try dynamic(Work.Scope(parts: [pianoID])) == .p)
        #expect(try dynamic(Work.Scope(strands: [rightHand])) == .p)
        #expect(try dynamic(Work.Scope(strands: [leftHand])) == .f)
    }

    @Test
    func sourceContext_selectionIsReadAtItsFirstAttack() throws {
        let work = TemplateSourceFixture.work()
        let piano = TemplateSourceFixture.piano(work)
        let g4 = try #require(piano.strands[0].noteTable.last?.noteID)
        let c3 = try #require(piano.strands[1].noteTable.first?.noteID)

        //
        // The selection's first attack is the left hand's C3, at 1.
        //
        let context = try Template.analyzeNoteEvents(in: work,
                                                     scope: Work.Scope(notes: [g4, c3]),
                                                     maximumOrder: 1,
                                                     name: "T").sourceContext

        #expect(context.dynamic == .f)
        #expect(context.instrument.name == "Oboe")
    }

    @Test
    func sourceContext_tieGoesToTheFirstStrand() throws {
        var work = TemplateSourceFixture.work(leftAttack: 0)
        let (_, leftHand) = TemplateSourceFixture.hands(work)
        let scope = Work.Scope(parts: [TemplateSourceFixture.pianoID(work)])

        //
        // Both hands attack at 0: the right hand first in score order, then the left.
        //
        #expect(try Template.analyzeNoteEvents(in: work, scope: scope, maximumOrder: 1, name: "T").sourceContext.dynamic == .p)

        try work.shiftStrand(leftHand, to: 0)

        #expect(try Template.analyzeNoteEvents(in: work, scope: scope, maximumOrder: 1, name: "T").sourceContext.dynamic == .f)
    }

    @Test
    func sources_roundTripThroughProject() throws {
        let tune = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let template = try analyzeAddingTemplate(tune).adding(.all, of: tune, name: "Twice")
        var project = Project()

        project.updateTemplate(template)

        let loaded = try #require(Project.load(from: project.save()).fetchTemplate(template.templateID))

        #expect(loaded.sources == template.sources)
        #expect(loaded.sources.count == 2)
    }
}
