// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

//
// A template's source context: the setting its first source started in, recorded at
// analysis and carried over to the works it generates.
//

struct TemplateSourceContextTests {
}

// MARK: -

extension TemplateSourceContextTests {
    @Test
    func adding_keepsOriginalContext() throws {
        let original = makeSourceContextWork(instrumentID: Fixtures.flute)
        let other = makeSourceContextWork(instrumentID: Fixtures.oboe)
        let template = try Template.analyzeNoteEvents(in: original, scope: .all, maximumOrder: 1, name: "Test")
        let added = try template.adding(.all, of: other, name: "Both")

        #expect(added.sourceContext == template.sourceContext)
        #expect(added.sourceContext.instrument.name == "Flute")
    }

    @Test
    func analyze_allTwelveTranspositions_hasNoKey() throws {
        let variants = Template.AnalysisOptions.Variants(transpositions: (1...11).map { ascending(UInt($0)) })
        let work = try makeKeyedSourceWork([(0, 2)])
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .keyboard))
        let template = try analyzeVariantsTemplate(converted, variants: variants)

        #expect(template.sourceContext.key == nil)
    }

    @Test
    func analyze_firstAttackBeforeFirstKeyEntry_hasNoKey() throws {
        let template = try Template.analyzeNoteEvents(in: makeKeyedSourceWork([(3, 2)]),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(template.sourceContext.key == nil)
    }

    @Test
    func analyze_firstAttackBeforeFirstMeterEntry_hasNoMeter() throws {
        let template = try Template.analyzeNoteEvents(in: makeMeteredSourceWork(makeMeterTable([(3, "3/4")])),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(template.sourceContext.meter == nil)
        #expect(template.sourceContext.barPosition == .zero)
    }

    @Test
    func analyze_freeMeter_hasNoBarPosition() throws {
        let template = try Template.analyzeNoteEvents(in: makeMeteredSourceWork(makeMeterTable([(0, "free")])),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(template.sourceContext.meter == .free)
        #expect(template.sourceContext.barPosition == .zero)
    }

    @Test
    func analyze_inversions_hasNoKey() throws {
        let template = try analyzeVariantsTemplate(makeKeyedSourceWork([(0, 2)]),
                                                   variants: .init(inverts: true))

        #expect(template.sourceContext.key == nil)
    }

    @Test
    func analyze_meterlessSource_hasNoMeter() throws {
        let template = try Template.analyzeNoteEvents(in: makePlainSourceWork(), scope: .all, maximumOrder: 1, name: "Test")

        #expect(template.sourceContext.meter == nil)
        #expect(template.sourceContext.barPosition == .zero)
    }

    @Test
    func analyze_octavesAndRetrogrades_keepKey() throws {
        let variants = Template.AnalysisOptions.Variants(transpositions: [ascending(.perfect8)],
                                                         retrogrades: true)
        let template = try analyzeVariantsTemplate(makeKeyedSourceWork([(0, 2)]), variants: variants)

        #expect(template.sourceContext.key == key(2))
    }

    @Test
    func analyze_recordsKeyAtFirstAttack() throws {
        let template = try Template.analyzeNoteEvents(in: makeKeyedSourceWork([(0, 2), (2, -3), (4, 1)]),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(template.sourceContext.key == key(-3))
    }

    @Test
    func analyze_scoreWork_recordsSettingAtFirstAttack() throws {
        let template = try Template.analyzeNoteEvents(in: makeSourceContextWork(), scope: .all, maximumOrder: 1, name: "Test")
        let context = template.sourceContext

        #expect(context.dynamic == .f)
        #expect(context.instrument.name == "Oboe")
        #expect(context.pan == Fixtures.leftPan)
        #expect(context.tempo == Fixtures.slowTempo)
    }

    @Test
    func analyze_startInPickup_countsPickupAsTailOfBar() throws {
        //
        // A one-beat pickup in 3/4, with the first attack at 0: that's beat 3.
        //
        var work = makeStandardScoreWork([(0, frac(1, 4), .c4), (frac(1, 4), frac(1, 4), .d4)])

        let meterTable = try makeMeterTable([(0, "3/4")], pickup: frac(1, 4))

        try work.modifyMeterTable { $0 = meterTable }

        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")

        #expect(template.sourceContext.meter == meter("3/4"))
        #expect(template.sourceContext.barPosition == scoreDuration(frac(1, 2)))
    }

    @Test
    func analyze_wallWork_hasNoMeter() {
        let work = Work(name: "Wall",
                        content: .standardWall([Part(name: "Voice",
                                                     noteTable: NoteTable<WallTime, Pitch>())],
                                               KeyTable()))
        let context = Template.SourceContext(work: work,
                                             source: Template.SourceScope(partID: work.partIDs[0], selection: .whole))

        #expect(context.meter == nil)
        #expect(context.barPosition == .zero)
    }

    @Test
    func analyze_wallWork_hasNoTempo() throws {
        var noteTable = NoteTable<WallTime, Pitch>()

        // swiftlint:disable:next force_unwrapping
        noteTable.insert(attack: .zero, duration: WallDuration(uintValue: 1_000_000)!, pitch: .c4)

        var dynamicMap = DynamicMap<WallTime>()

        dynamicMap.insert(time: .zero, dynamic: .pp)

        let work = Work(name: "Wall",
                        content: .standardWall([Part(name: "Voice",
                                                     noteTable: noteTable,
                                                     dynamicMap: dynamicMap)],
                                               KeyTable()))
        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")

        #expect(template.sourceContext.tempo == nil)
        #expect(template.sourceContext.dynamic == .pp)
    }

    @Test
    func analyze_wallWork_keepsKeyUnlessAsked() throws {
        let work = try Work(name: "Wall",
                            content: .standardWall([makeWallSourcePart()],
                                                   makeWallKeyTable([(0, 2), (500, -1)])))
        let source = Template.SourceScope(partID: work.partIDs[0], selection: .whole)

        #expect(Template.SourceContext(work: work, source: source).key == key(2))
        #expect(Template.SourceContext(work: work, source: source, keepsKey: false).key == nil)
    }

    @Test
    func generate_catalogInstrument_becomesDefaultWithOrigin() throws {
        let clarinet = InstrumentCatalog.Entry.clarinetInBFlat.instrument()
        let clarinetID = InstrumentID()
        var part = makePlainSourcePart()

        part.instrumentTable.insert(time: .zero, instrumentID: clarinetID)

        let work = Work(name: "Clarinet",
                        content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instruments: [clarinetID: clarinet])
        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        guard case let .standardScore(parts, _, _, _) = generated.content.cases
        else { Issue.record("not standard score"); return }

        #expect(generated.instruments.count == 1)
        #expect(generated.defaultInstrument == clarinet)
        #expect(generated.defaultInstrument.origin?.catalogID == InstrumentCatalog.Entry.clarinetInBFlat.catalogID)
        #expect(try #require(parts.first).instrumentTable.isEmpty)
    }

    @Test
    func generate_defaultContext_leavesMapsEmpty() throws {
        let template = try Template.analyzeNoteEvents(in: makePlainSourceWork(), scope: .all, maximumOrder: 1, name: "Test")

        #expect(template.sourceContext == Template.SourceContext(tempo: .default))

        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        guard case let .standardScore(parts, tempoMap, _, _) = generated.content.cases
        else { Issue.record("not standard score"); return }

        let part = try #require(parts.first)

        #expect(part.dynamicMap.isEmpty)
        #expect(part.instrumentTable.isEmpty)
        #expect(part.panMap.isEmpty)
        #expect(tempoMap.isEmpty)
    }

    @Test
    func generate_freeMeter_writesFreeMeterWithoutPickup() throws {
        let template = try Template.analyzeNoteEvents(in: makeMeteredSourceWork(makeMeterTable([(0, "free")])),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        #expect(generated.meterTable?.map(\.meter) == [.free])
        #expect(generated.meterTable?.pickup == .zero)
    }

    @Test
    func generate_gapAtFirstAttack_takesSourceDefault() throws {
        let flute = try #require(Instrument(name: "Flute"))
        let fluteID = InstrumentID()
        let work = Work(name: "Flute",
                        content: .standardScore([makePlainSourcePart()], TempoMap(), MeterTable(), KeyTable()),
                        instruments: [fluteID: flute],
                        defaultInstrumentID: fluteID)
        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        #expect(template.sourceContext.instrument == flute)
        #expect(generated.defaultInstrument == flute)
    }

    @Test
    func generate_meterlessSource_givesEmptyTable() throws {
        let template = try Template.analyzeNoteEvents(in: makePlainSourceWork(), scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        #expect(generated.meterTable == MeterTable())
    }

    @Test
    func generate_mixingTemplates_keepsFirstSourcesMeter() throws {
        let threeFour = try Template.analyzeNoteEvents(in: makeMeteredSourceWork(makeMeterTable([(0, "3/4")])),
                                                       scope: .all,
                                                       maximumOrder: 1,
                                                       name: "3/4")
        let sixEight = try Template.analyzeNoteEvents(in: makeMeteredSourceWork(makeMeterTable([(0, "6/8")])),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "6/8")
        let generated = try threeFour.generateWork(name: "Out",
                                                   partName: "Part",
                                                   options: blendOptions(with: sixEight, weight: 0.5),
                                                   seed: 1,
                                                   mixingWith: [sixEight])

        #expect(generated.meterTable?.map(\.meter) == [meter("3/4")])
    }

    @Test
    func generate_sourceOnBeat3Of3_4_givesOneBeatPickup() throws {
        //
        // The plain source part's first attack is at 2, which is beat 3 of the third bar of 3/4.
        //
        let template = try Template.analyzeNoteEvents(in: makeMeteredSourceWork(makeMeterTable([(0, "3/4")])),
                                                      scope: .all,
                                                      maximumOrder: 1,
                                                      name: "Test")

        #expect(template.sourceContext.meter == meter("3/4"))
        #expect(template.sourceContext.barPosition == scoreDuration(frac(1, 2)))

        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)
        let meterTable = try #require(generated.meterTable)

        #expect(meterTable.map(\.meter) == [meter("3/4")])
        #expect(meterTable.first?.scoreTime == .zero)
        #expect(meterTable.pickup == .quarter)
        #expect(meterTable.position(at: .zero)?.beat == 3)
    }

    @Test
    func generate_startsInSourceContext() throws {
        let template = try Template.analyzeNoteEvents(in: makeSourceContextWork(), scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        guard case let .standardScore(parts, tempoMap, _, _) = generated.content.cases
        else { Issue.record("not standard score"); return }

        let part = try #require(parts.first)

        #expect(part.dynamicMap.count == 1)
        #expect(part.dynamicMap[.zero] == .f)
        #expect(part.instrumentTable.isEmpty)
        #expect(generated.defaultInstrument.name == "Oboe")
        #expect(part.panMap.count == 1)
        #expect(part.panMap[.zero] == Fixtures.leftPan)
        #expect(tempoMap.count == 1)
        #expect(tempoMap[.zero] == Fixtures.slowTempo)
    }

    @Test
    func generate_vanillaSource_givesVanilla() throws {
        let template = try Template.analyzeNoteEvents(in: makePlainSourceWork(), scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        #expect(generated.instruments.count == 1)
        #expect(generated.defaultInstrument == .vanilla)
    }

    @Test
    func generate_wallWork_writesSourceKeyAtZero() throws {
        let work = try Work(content: .standardWall([makeWallSourcePart()],
                                                   makeWallKeyTable([(0, 3)])))
        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        #expect(template.sourceContext.key == key(3))
        #expect(try generated.wallKeyTable == makeWallKeyTable([(0, 3)]))
    }

    @Test
    func generate_writesSourceKeyAtZero() throws {
        var table = KeyTable<ScoreTime>()

        try table.insert(time: .zero, key: key(-2), extras: sampleExtras("minor"))

        let work = Work(content: .standardScore([makePlainSourcePart()], TempoMap(), MeterTable(), table))
        let template = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")
        let generated = try template.generateWork(name: "Out", partName: "Part", order: 1, limit: 4)

        // The mode extra isn't carried, so the generated key has no name.
        #expect(try generated.scoreKeyTable == makeKeyTable([(0, -2)]))
    }

    @Test
    func keyTable_emptyWithoutKey() {
        #expect(Template.SourceContext().keyTable() == KeyTable<ScoreTime>())
        #expect(Template.SourceContext(key: key(4)).keyTable()
                    == (try? makeKeyTable([(0, 4)])))
        #expect(Template.SourceContext(key: key(4)).keyTable()
                    == (try? makeWallKeyTable([(0, 4)])))
    }

    @Test
    func meterTable_onBarline_hasNoPickup() {
        let context = Template.SourceContext(meter: meter("6/8"))
        let meterTable = context.meterTable()

        #expect(meterTable.map(\.meter) == [meter("6/8")])
        #expect(meterTable.pickup == .zero)
    }

    @Test
    func missingPart_givesDefaults() {
        let context = Template.SourceContext(work: makeSourceContextWork(),
                                             source: Template.SourceScope(partID: PartID(), selection: .whole))

        //
        // Without a part there's no first attack, so the tempo is the one at time zero.
        //
        #expect(context == Template.SourceContext(tempo: Tempo(120)))
    }

    @Test
    func part_hasNoPedals() throws {
        let template = try Template.analyzeNoteEvents(in: makeSourceContextWork(), scope: .all, maximumOrder: 1, name: "Test")
        let part = template.sourceContext.part(name: "Generated",
                                               noteTable: NoteTable<ScoreTime, Pitch>())

        #expect(part.pedals.isEmpty)
    }

    @Test
    func sourceContext_keepsThePulse() throws {
        let table = try makePulsedMeterTable("7/8", Fixtures.pulse223)
        let work = try makeMeterWork(meterTable: table, notes: [frac(1, 4), 1])
        let partID = try #require(standardScoreParts(of: work).first?.partID)
        let context = Template.SourceContext(work: work,
                                             source: Template.SourceScope(partID: partID, selection: .whole))

        #expect(context.customPulse == Fixtures.pulse223)
        #expect(context.meterTable().first?.customPulse == Fixtures.pulse223)
        #expect(try JSONDecoder().decode(Template.SourceContext.self, from: JSONEncoder().encode(context)) == context)
    }

    @Test
    func sourceContext_roundTripsThroughProject() throws {
        let template = try Template.analyzeNoteEvents(in: makeSourceContextWork(), scope: .all, maximumOrder: 1, name: "Test")
        var project = Project()

        project.updateTemplate(template)

        let loaded = try #require(Project.load(from: project.save()).fetchTemplate(template.templateID))

        #expect(loaded.sourceContext == template.sourceContext)
    }

    @Test
    func sourceContext_withoutNotes_takesThePulseAtZero() throws {
        let work = try makeMeterWork(meterTable: makePulsedMeterTable("7/8", Fixtures.pulse223), notes: [])
        let partID = try #require(standardScoreParts(of: work).first?.partID)
        let context = Template.SourceContext(work: work,
                                             source: Template.SourceScope(partID: partID, selection: .whole))

        #expect(context.meter == meter("7/8"))
        #expect(context.customPulse == Fixtures.pulse223)
        #expect(context.barPosition == .zero)
    }
}
