// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkStrandGenerationTests {
}

// MARK: -

extension WorkStrandGenerationTests {
    @Test
    func generateStrand_failure_changesNothing() throws {
        let template = try makeBranchingTemplate()
        var work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let original = try JSONEncoder().encode(work)
        let missingID = PartID()

        #expect(throws: Work.Error.unknownPartID(missingID)) {
            try work.generateStrand(from: template,
                                    into: .newStrand(name: "", partID: missingID),
                                    startingAt: .score(0),
                                    options: makeStrandOptions(),
                                    seed: 1)
        }

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.generateStrand(from: template,
                                    into: .newPart(name: ""),
                                    startingAt: .wall(.zero),
                                    options: makeStrandOptions(),
                                    seed: 1)
        }

        #expect(throws: Template.Error.invalidOrder(1)) {
            try work.generateStrand(from: template,
                                    into: .newPart(name: ""),
                                    startingAt: .score(0),
                                    options: makeStrandOptions(order: 5),
                                    seed: 1)
        }

        var keyboardWork = try WorkGoldenFixture.keyboardScoreWork()

        #expect(throws: Work.Error.pitchNotationMismatch(expected: .keyboard)) {
            try keyboardWork.generateStrand(from: template,
                                            into: .newPart(name: ""),
                                            startingAt: .score(0),
                                            options: makeStrandOptions(),
                                            seed: 1)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.generateStrand(from: template,
                                    into: .newPart(name: ""),
                                    startingAt: .score(0),
                                    options: makeStrandOptions(),
                                    seed: 1)
        }

        work.isLocked = false

        #expect(work.partCount == 1)
        #expect(work.instruments.count == 1)
        #expect(try JSONDecoder().decode(Work.self, from: original).instruments == work.instruments)
    }

    @Test
    func generateStrand_newPart_bringsTheTemplatesSetting() throws {
        let flute = try #require(Instrument(name: "Flute"))
        let template = try makeInstrumentedTemplate("Source", playing: flute)
        var work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)

        let strandID = try work.generateStrand(from: template,
                                               into: .newPart(name: "Left Hand"),
                                               startingAt: .score(8),
                                               options: makeStrandOptions(),
                                               seed: 5)
        let part = try #require(work.part(work.partIDs[1], as: Part<ScoreTime, Pitch>.self))
        let expected = try standardScoreNoteTable(of: template.generateWork(name: "", partName: "", options: makeStrandOptions(), seed: 5))

        #expect(part.name == "Left Hand")
        #expect(part.strandIDs == [strandID])
        #expect(part.dynamicMap.isEmpty)
        #expect(work.instrument(in: part, at: 0) == flute)
        #expect(work.defaultInstrument == .vanilla)
        #expect(part.strands[0].noteTable.map(\.startPitch) == expected.map(\.startPitch))
        #expect(part.strands[0].noteTable.first?.attack == 8)
        #expect(work.strandGenerations.map(\.strandID) == [strandID])
        #expect(work.strandGeneration(for: strandID)?.start == .score(8))
        #expect(work.strandGeneration(for: strandID)?.template == Template.OtherTemplate(template))

        //
        // The instrument is there now, so another part shares it.
        //
        try work.generateStrand(from: template,
                                into: .newPart(name: "Again"),
                                startingAt: .score(0),
                                options: makeStrandOptions(),
                                seed: 5)

        #expect(work.instruments.count == 2)
    }

    @Test
    func generateStrand_newStrand_followsItsPart() throws {
        let template = try makeInstrumentedTemplate("Source", playing: #require(Instrument(name: "Flute")))
        var work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let partID = work.partIDs[0]

        let strandID = try work.generateStrand(from: template,
                                               into: .newStrand(name: "Lower", partID: partID),
                                               startingAt: .score(0),
                                               options: makeStrandOptions(),
                                               seed: 5)
        let part = try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self))

        #expect(work.partCount == 1)
        #expect(work.instruments.count == 1)
        #expect(part.strands.map(\.name) == ["", "Lower"])
        #expect(part.strands[1].strandID == strandID)
        #expect(part.strands[1].instrumentTable == nil)
        #expect(part.strands[1].dynamicMap == nil)
    }

    @Test
    func generateStrand_wallTime_startsWhereAsked() throws {
        let source = try WorkGoldenFixture.standardWallWork()
        let template = try Template.analyzeNoteEvents(in: source, scope: .all, maximumOrder: 1, name: "Wall")
        let options = Template.AnyGenerationOptions.standardWall(.init(length: .noteCount(6)))
        let start = try #require(WallTime(uintValue: 2_000_000))
        var work = Work(content: .standardWall([], KeyTable()))

        let strandID = try work.generateStrand(from: template,
                                               into: .newPart(name: "New"),
                                               startingAt: .wall(start),
                                               options: options,
                                               seed: 3)
        let plain = try template.generateWork(name: "", partName: "", options: options, seed: 3)
        let part = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self))
        let plainPart = try #require(plain.part(plain.partIDs[0], as: Part<WallTime, Pitch>.self))
        let offset = try #require(WallTime.zero.duration(to: start))

        #expect(!part.strands[0].noteTable.isEmpty)
        #expect(part.strands[0].noteTable.map(\.attack) == plainPart.strands[0].noteTable.compactMap { $0.attack.moved(by: offset) })
        #expect(try work.strandMatchesGeneration(strandID, from: [template]))
    }

    @Test
    func records_areEncoded() throws {
        let (work, strandID, _) = try makeGeneratedStrandWork()
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.strandGenerations == work.strandGenerations)
        #expect(decoded.strandGeneration(for: strandID) != nil)

        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(work)) as? [String: Any])
        let records = try #require(object["strandGenerations"] as? [Any])

        object["strandGenerations"] = records + records

        let repeated = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.self, from: repeated)
        }

        object["strandGenerations"] = nil

        let missing = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.self, from: missing)
        }
    }

    @Test
    func records_goWithTheirStrands() throws {
        let (work, strandID, _) = try makeGeneratedStrandWork()
        let partID = work.partIDs[0]

        //
        // Copies of a work keep them, but not copies of a part, nor converted works.
        //
        #expect(work.duplicated().strandGenerations == work.strandGenerations)
        #expect(work.warped()?.strandGenerations.isEmpty == true)

        var edited = work

        try edited.duplicatePart(partID)

        #expect(edited.strandGenerations == work.strandGenerations)

        edited = work

        try edited.renameStrand(strandID, to: "New Name")

        #expect(edited.strandGenerations == work.strandGenerations)

        try edited.removeStrand(strandID)

        #expect(edited.strandGenerations.isEmpty)

        edited = work

        try edited.removePart(partID)

        #expect(edited.strandGenerations.isEmpty)

        edited = work

        try edited.replaceContent(with: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(edited.strandGenerations.isEmpty)
    }

    @Test
    func regenerateStrand_emptiedStrand_usesTheRecordedStart() throws {
        var (work, strandID, template) = try makeGeneratedStrandWork()

        try setStandardScoreNotes(of: strandID, in: &work) { $0 = NoteTable() }

        #expect(try !work.strandMatchesGeneration(strandID, from: [template]))

        try work.regenerateStrand(strandID, from: [template], options: makeStrandOptions(), seed: 5)

        #expect(try standardScoreStrand(strandID, in: work).noteTable.first?.attack == 4)
        #expect(try work.strandMatchesGeneration(strandID, from: [template]))
    }

    @Test
    func regenerateStrand_keepsAllButTheNotes() throws {
        var (work, strandID, template) = try makeGeneratedStrandWork()

        try work.renameStrand(strandID, to: "Kept")
        try work.setBalance(3, ofStrand: strandID)
        try work.giveOwnDynamicMap(to: strandID)

        let before = try standardScoreStrand(strandID, in: work)

        try work.regenerateStrand(strandID, from: [template], options: makeStrandOptions(), seed: 6)

        let after = try standardScoreStrand(strandID, in: work)

        #expect(after.name == "Kept")
        #expect(after.balance == 3)
        #expect(after.dynamicMap != nil)
        #expect(after.noteTable.map(\.startPitch) != before.noteTable.map(\.startPitch))
        #expect(work.strandGenerations.map(\.seed) == [6])
        #expect(work.strandGeneration(for: strandID)?.start == .score(4))
        #expect(try work.strandMatchesGeneration(strandID, from: [template]))

        //
        // The first seed gives the first notes again.
        //
        try work.regenerateStrand(strandID, from: [template], options: makeStrandOptions(), seed: 5)

        #expect(try standardScoreStrand(strandID, in: work).noteTable.map(\.startPitch) == before.noteTable.map(\.startPitch))
        #expect(try standardScoreStrand(strandID, in: work).noteTable.map(\.attack) == before.noteTable.map(\.attack))
    }

    @Test
    func regenerateStrand_movedStrand_staysWhereItWasMoved() throws {
        var (work, strandID, template) = try makeGeneratedStrandWork()
        let before = try standardScoreStrand(strandID, in: work).noteTable

        try setStandardScoreNotes(of: strandID, in: &work) { try $0.move(by: DirectedDuration(duration: 3, direction: .forward)) }

        #expect(try work.strandMatchesGeneration(strandID, from: [template]))

        try work.regenerateStrand(strandID, from: [template], options: makeStrandOptions(), seed: 5)

        #expect(work.strandGeneration(for: strandID)?.start == .score(7))
        #expect(try standardScoreStrand(strandID, in: work).noteTable.map(\.startPitch) == before.map(\.startPitch))
        #expect(try standardScoreStrand(strandID, in: work).noteTable.first?.attack == 7)
    }

    //
    // Changes to the opening notes aren't a move, whether or not the strand has been moved too.
    //
    @Test(arguments: [0, 3] as [ScoreDuration], [1, 2, 3])
    func regenerateStrand_openingNotesRemoved_staysInPlace(_ duration: ScoreDuration,
                                                           _ count: Int) throws {
        var (work, strandID, template) = try makeGeneratedStrandWork()
        let before = try standardScoreStrand(strandID, in: work).noteTable

        try setStandardScoreNotes(of: strandID, in: &work) { noteTable in
            try noteTable.move(by: DirectedDuration(duration: duration, direction: duration.isZero ? .same : .forward))
            try noteTable.transpose(by: DirectedInterval(interval: .major2, direction: .ascending))

            for noteID in noteTable.map(\.noteID).prefix(count) {
                _ = noteTable.remove(noteID: noteID)
            }
        }

        try work.regenerateStrand(strandID, from: [template], options: makeStrandOptions(), seed: 5)

        #expect(work.strandGeneration(for: strandID)?.start == .score(duration.isZero ? 4 : 7))
        #expect(try standardScoreStrand(strandID, in: work).noteTable.map(\.startPitch) == before.map(\.startPitch))
    }

    //
    // Music that opens with a rest starts before its first note, so moving the strand to put that
    // note at zero would start it before zero.
    //
    @Test
    func regenerateStrand_openingRest_isKeptWhereItFits() throws {
        let template = try makeBranchingTemplate()
        let options = Template.AnyGenerationOptions.standardScore(.init(length: .noteCount(12),
                                                                        startsAtBegin: false,
                                                                        stopsAtEnd: false,
                                                                        backsOff: true))
        let seed = try #require((UInt64(0)..<200).first { seed in
            let plain = try? template.generateWork(name: "", partName: "", options: options, seed: seed)

            return try plain.map { try standardScoreNoteTable(of: $0).first?.attack == 1 } ?? false
        })
        var work = Work(name: "Tune")

        let strandID = try work.generateStrand(from: template,
                                               into: .newPart(name: ""),
                                               startingAt: .score(4),
                                               options: options,
                                               seed: seed)

        #expect(try standardScoreStrand(strandID, in: work).noteTable.first?.attack == 5)

        try setStandardScoreNotes(of: strandID, in: &work) { try $0.move(by: DirectedDuration(duration: 2, direction: .forward)) }
        try work.regenerateStrand(strandID, from: [template], options: options, seed: seed)

        #expect(work.strandGeneration(for: strandID)?.start == .score(6))
        #expect(try standardScoreStrand(strandID, in: work).noteTable.first?.attack == 7)

        try setStandardScoreNotes(of: strandID, in: &work) { try $0.move(by: DirectedDuration(duration: 7, direction: .backward)) }
        try work.regenerateStrand(strandID, from: [template], options: options, seed: seed)

        #expect(work.strandGeneration(for: strandID)?.start == .score(0))
        #expect(try standardScoreStrand(strandID, in: work).noteTable.first?.attack == 1)
    }

    @Test
    func regenerateStrand_refusals() throws {
        var (work, strandID, template) = try makeGeneratedStrandWork()
        let plainID = try work.addStrand(to: work.partIDs[0])
        let missingID = StrandID()

        #expect(throws: Work.Error.strandNotGenerated(plainID)) {
            try work.regenerateStrand(plainID, from: [template], options: makeStrandOptions(), seed: 1)
        }
        #expect(throws: Work.Error.unknownStrandID(missingID)) {
            try work.regenerateStrand(missingID, from: [template], options: makeStrandOptions(), seed: 1)
        }
        #expect(throws: Template.Error.templateNotFound(template.templateID)) {
            try work.regenerateStrand(strandID, from: [], options: makeStrandOptions(), seed: 1)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.regenerateStrand(strandID, from: [template], options: makeStrandOptions(), seed: 1)
        }
        #expect(work.strandGenerations.map(\.seed) == [5])
    }

    @Test
    func strandMatchesGeneration_afterEdits() throws {
        let (work, strandID, template) = try makeGeneratedStrandWork()

        #expect(try work.strandMatchesGeneration(strandID, from: [template]))

        var edited = work
        let noteID = try #require(standardScoreStrand(strandID, in: work).noteTable.first?.noteID)

        try setStandardScoreNotes(of: strandID, in: &edited) { _ = $0.remove(noteID: noteID) }

        #expect(try !edited.strandMatchesGeneration(strandID, from: [template]))

        edited = work

        try setStandardScoreNotes(of: strandID, in: &edited) { try $0.transpose(by: DirectedInterval(interval: .major2, direction: .ascending)) }

        #expect(try !edited.strandMatchesGeneration(strandID, from: [template]))
    }

    @Test
    func strandMatchesGeneration_refusals() throws {
        var (work, strandID, template) = try makeGeneratedStrandWork()
        let plainID = try work.addStrand(to: work.partIDs[0])
        let missingID = StrandID()

        #expect(throws: Work.Error.strandNotGenerated(plainID)) {
            try work.strandMatchesGeneration(plainID, from: [template])
        }
        #expect(throws: Work.Error.unknownStrandID(missingID)) {
            try work.strandMatchesGeneration(missingID, from: [template])
        }
        #expect(throws: Template.Error.templateNotFound(template.templateID)) {
            try work.strandMatchesGeneration(strandID, from: [])
        }
    }

    @Test
    func suits_onlyItsOwnTimeBasisAndNotation() throws {
        let (work, strandID, _) = try makeGeneratedStrandWork()
        let record = try #require(work.strandGeneration(for: strandID))

        #expect(record.suits(timeBasis: .score, pitchNotation: .standard))
        #expect(!record.suits(timeBasis: .wall, pitchNotation: .standard))
        #expect(!record.suits(timeBasis: .score, pitchNotation: .keyboard))

        let mixed = Work.StrandGeneration(strandID: strandID,
                                          template: record.template,
                                          options: record.options,
                                          seed: record.seed,
                                          start: .wall(.zero))

        #expect(!mixed.suits(timeBasis: .score, pitchNotation: .standard))
    }
}
