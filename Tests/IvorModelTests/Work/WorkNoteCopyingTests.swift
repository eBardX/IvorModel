// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkNoteCopyingTests {
    private let inPlace = DirectedDuration(duration: ScoreDuration.zero, direction: .same)
}

// MARK: -

extension WorkNoteCopyingTests {
    @Test
    func copyNotes_toNewStrands_followThePartByDefault() throws {
        var source = StrandFixture.work()
        let leftHand = StrandFixture.hands(source).1

        try source.setBalance(-4, ofStrand: leftHand)

        var work = StrandFixture.work()
        let fluteID = StrandFixture.fluteID(work)
        let original = StrandFixture.flute(work)
        let instruments = work.instruments
        let copied = try work.copyNotes(Set(StrandFixture.piano(source).noteIDs),
                                        from: source,
                                        toNewStrandsOf: fluteID,
                                        movedBy: scoreOffset(1, .forward))
        let flute = StrandFixture.flute(work)

        #expect(copied.partIDs.isEmpty)
        #expect(flute.strandIDs == original.strandIDs + copied.strandIDs)
        #expect(flute.strands.map(\.name) == ["", "RH", "LH"])
        #expect(flute.strands.allSatisfy { $0.instrumentTable == nil && $0.dynamicMap == nil && $0.balance == 0 })
        #expect(flute.strands[1].noteTable.map(\.attack) == [1, 2])
        #expect(flute.pedals.isEmpty)
        #expect(flute.panMap.isEmpty)
        #expect(work.instruments == instruments)

        //
        // The flute's own roll is group 1, and the piano's, across both hands, is group 2.
        //
        #expect(flute.strands.map(\.noteTable.arpeggioGroups) == [[1], [2], [2]])
        #expect(work.content.invariantError == nil)
    }

    @Test
    func copyNotes_toNewStrands_keepingInstrumentAndDynamics() throws {
        var source = StrandFixture.work()
        let leftHand = StrandFixture.hands(source).1

        try source.setBalance(-4, ofStrand: leftHand)
        try source.setExtras(sampleExtras("strand"), ofStrand: leftHand)

        var work = emptyWork()
        let partID = try work.addPart(name: "Keys")

        try work.copyNotes(Set(StrandFixture.piano(source).noteIDs),
                           from: source,
                           toNewStrandsOf: partID,
                           keepingInstrumentAndDynamics: true,
                           movedBy: scoreOffset(1, .forward))

        let part = try scorePart(work, partID)
        let names = part.strands.map { strand in
            strand.instrumentTable?.map { $0.instrumentID.flatMap { work.instrument($0)?.name } }
        }

        #expect(names == [nil, ["Oboe"], ["Oboe"]])
        #expect(part.strands.map { $0.instrumentTable?.map(\.time) } == [nil, [0], [0]])
        #expect(part.strands.map { $0.dynamicMap?.map(\.dynamic) } == [nil, [.p], [.f]])
        #expect(part.strands.map { $0.dynamicMap?.map(\.time) } == [nil, [1], [1]])
        #expect(part.strands.map(\.balance) == [0, 0, -4])
        #expect(part.strands[2].extras == sampleExtras("strand"))
        #expect(part.instrumentTable.isEmpty)
        #expect(part.pedals.isEmpty)
    }

    @Test
    func copyNotes_toNewStrands_unknownPart() {
        var work = StrandFixture.work()
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            try work.copyNotes([], from: work, toNewStrandsOf: partID, movedBy: inPlace)
        }
    }

    @Test
    func copyNotes_toNewStrands_wallTime() throws {
        let source = try WorkGoldenFixture.standardWallWork()
        var work = source
        let offset = DirectedDuration(duration: wallDuration(500), direction: .forward)

        try work.copyNotes(allNoteIDs(source), from: source, toNewStrandsOf: work.partIDs[0], movedBy: offset)

        let part = try #require(work.part(work.partIDs[0], as: Part<WallTime, Pitch>.self))

        #expect(part.strands.map(\.noteTable.count) == [3, 3])
        #expect(part.strands[1].noteTable.map(\.attack) == [500, 1_500, 2_500].map(wallTime))
        #expect(part.strands.map(\.noteTable.arpeggioGroups) == [[1], [2]])
    }

    @Test
    func copyNotesToNewParts_addsOnePartPerSourcePart() throws {
        let source = StrandFixture.work()
        var work = StrandFixture.work()
        let oldPartIDs = work.partIDs
        let noteIDs = allNoteIDs(source)
        let copied = try work.copyNotesToNewParts(noteIDs, from: source, movedBy: inPlace)
        let piano = try scorePart(work, copied.partIDs[0])
        let flute = try scorePart(work, copied.partIDs[1])

        #expect(work.partIDs == oldPartIDs + copied.partIDs)
        #expect(copied.strandIDs == piano.strandIDs + flute.strandIDs)
        #expect(Set(copied.noteIDs.keys) == noteIDs)
        #expect(Set(copied.noteIDs.values) == Set(piano.noteIDs + flute.noteIDs))
        #expect(Set(copied.noteIDs.values).isDisjoint(with: noteIDs))
        #expect(piano.name == "Piano")
        #expect(piano.strands.map(\.name) == ["RH", "LH"])
        #expect(flute.name == "Flute")

        //
        // The piano's roll is across both hands, and still one roll.
        //
        #expect(piano.arpeggioGroups.count == 1)
        #expect(piano.strands.allSatisfy { $0.noteTable.arpeggioGroups.count == 1 })
        #expect(work.content.invariantError == nil)
    }

    @Test
    func copyNotesToNewParts_aFailedMove_namesTheSourcePart() {
        var work = emptyWork()
        let source = StrandFixture.work()

        do {
            try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: scoreOffset(1, .backward))

            Issue.record("The move should fail")
        } catch {
            guard case let .transformFailure(kind, partID, _) = error
            else {
                Issue.record("Unexpected error: \(error)")

                return
            }

            #expect(kind == .move)
            #expect(partID == StrandFixture.pianoID(source))
        }
    }

    @Test
    func copyNotesToNewParts_aFailure_changesNothing() throws {
        var work = emptyWork()
        let source = StrandFixture.work()
        let original = work

        #expect(throws: Work.Error.self) {
            try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: scoreOffset(1, .backward))
        }
        #expect(work.partIDs == original.partIDs)
        #expect(work.content.body.noteIDs == original.content.body.noteIDs)
        #expect(work.instruments == original.instruments)
    }

    @Test
    func copyNotesToNewParts_aGapInTheSource_becomesItsDefaultInstrument() throws {
        let source = makeInstrumentGapWork()
        var work = emptyWork()
        let copied = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: inPlace)
        let part = try scorePart(work, copied.partIDs[0])
        let names = part.instrumentTable.map { $0.instrumentID.flatMap { work.instrument($0)?.name } }
        let defaultName = source.defaultInstrument.name

        #expect(part.instrumentTable.map(\.time) == [0, 1, 2, 3])
        #expect(names == [defaultName, "Flute", defaultName, "Oboe"])
    }

    @Test
    func copyNotesToNewParts_bringsHarpTables() throws {
        let source = try renderingWork([muffledHarpPart()])
        let original = try scorePart(source, source.partIDs[0])
        var work = emptyWork()
        let copied = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: scoreOffset(2, .forward))
        let part = try scorePart(work, copied.partIDs[0])
        let span = try #require(original.timeRange)
        let trimmed = original.trimmingTables(to: span)

        #expect(!part.harpPedals.isEmpty)
        #expect(part.harpPedals.map(\.pedals) == trimmed.harpPedals.map(\.pedals))
        #expect(part.harpPedals.map(\.time.numberValue) == trimmed.harpPedals.map { $0.time.numberValue + 2 })
        #expect(part.harpMuffles.map(\.muffle) == trimmed.harpMuffles.map(\.muffle))
    }

    @Test
    func copyNotesToNewParts_bringsWhatBelongsToThePart() throws {
        let source = try WorkGoldenFixture.standardScoreWork()
        let original = try scorePart(source, source.partIDs[0])
        var work = emptyWork()
        let copied = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: inPlace)
        let part = try scorePart(work, copied.partIDs[0])

        #expect(part.partID != original.partID)
        #expect(part.name == original.name)
        #expect(part.extras == original.extras)
        #expect(part.interpretationRules == original.interpretationRules)
        #expect(part.targetGrade == original.targetGrade)
        #expect(part.dynamicMap.map(\.dynamic) == original.dynamicMap.map(\.dynamic))
        #expect(part.markTable.map(\.mark) == original.markTable.map(\.mark))
        #expect(part.pedals[.sustain]?.map(\.time) == original.pedals[.sustain]?.map(\.time))
        #expect(part.strands[0].noteTable.map(\.extras) == original.strands[0].noteTable.map(\.extras))
        #expect(part.strands[0].noteTable.map(\.ornamentation) == original.strands[0].noteTable.map(\.ornamentation))
        #expect(work.interpretationRules == nil)
        #expect(work.extras == nil)
    }

    @Test
    func copyNotesToNewParts_halfOfASlur_dropsTheUnpairedHalf() throws {
        let source = slurredViolinWork()
        let start = try #require(violinStrands(source)[0].noteTable.first?.noteID)
        var work = emptyWork()
        let copied = try work.copyNotesToNewParts([start], from: source, movedBy: inPlace)
        let part = try scorePart(work, copied.partIDs[0])

        //
        // The strand with none of the notes isn't copied.
        //
        #expect(part.strands.map(\.name) == ["Melody"])
        #expect(slurMarkers(in: part.strands[0]) == [[]])
    }

    @Test
    func copyNotesToNewParts_instruments_addsADefinitionOnce() throws {
        let source = StrandFixture.work()
        var work = emptyWork()
        let copied = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: inPlace)
        let oboeID = try #require(scorePart(work, copied.partIDs[0]).instrumentTable.first?.instrumentID)

        #expect(oboeID != Fixtures.oboe)
        #expect(work.instrument(oboeID) == source.instrument(Fixtures.oboe))

        let count = work.instruments.count
        let again = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: inPlace)

        #expect(work.instruments.count == count)
        #expect(try scorePart(work, again.partIDs[0]).instrumentTable.map(\.instrumentID) == [oboeID])
    }

    @Test
    func copyNotesToNewParts_instruments_bringsOnlyThoseNamed() throws {
        let source = StrandFixture.work()
        let pianoNotes = Set(StrandFixture.piano(source).noteIDs)
        var work = emptyWork()
        let count = work.instruments.count

        try work.copyNotesToNewParts(pianoNotes, from: source, movedBy: inPlace)

        #expect(work.instruments.count == count + 1)
    }

    @Test
    func copyNotesToNewParts_instruments_sameWorkAddsBackARemovedDefinition() throws {
        var work = StrandFixture.work()
        let snapshot = work

        try work.removePart(StrandFixture.pianoID(work))
        try work.removeInstrument(Fixtures.oboe)

        let copied = try work.copyNotesToNewParts(allNoteIDs(snapshot), from: snapshot, movedBy: inPlace)
        let oboeID = try #require(scorePart(work, copied.partIDs[0]).instrumentTable.first?.instrumentID)

        #expect(work.instrument(oboeID)?.name == "Oboe")
    }

    @Test
    func copyNotesToNewParts_instruments_sameWorkKeepsAnEditedDefinition() throws {
        var work = StrandFixture.work()
        let snapshot = work

        let renamed = try #require(Instrument(name: "Oboe d’Amore"))

        try work.modifyInstrument(Fixtures.oboe) { $0 = renamed }

        let count = work.instruments.count
        let copied = try work.copyNotesToNewParts(allNoteIDs(snapshot), from: snapshot, movedBy: inPlace)

        #expect(try scorePart(work, copied.partIDs[0]).instrumentTable.map(\.instrumentID) == [Fixtures.oboe])
        #expect(work.instruments.count == count)
    }

    @Test(arguments: [(TimeDirection.backward, [1, 2, 3, 4] as [ScoreTime]),
                      (.forward, [3, 4, 5, 6])])
    func copyNotesToNewParts_movesTheNotesAndTables(direction: TimeDirection,
                                                    attacks: [ScoreTime]) throws {
        let source = makeSourceContextWork()
        var work = emptyWork()
        let copied = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: scoreOffset(1, direction))
        let part = try scorePart(work, copied.partIDs[0])
        let instrumentID = try #require(part.instrumentTable.first?.instrumentID)

        #expect(part.strands[0].noteTable.map(\.attack) == attacks)

        //
        // What was in force when the first note sounded goes with it, except that the instrument
        // is in force from the start of the work, so that its default isn't listed as played.
        //
        #expect(part.dynamicMap.map(\.time) == [attacks[0]])
        #expect(part.dynamicMap.map(\.dynamic) == [.f])
        #expect(part.panMap.map(\.time) == [attacks[0]])
        #expect(part.panMap.map(\.pan) == [Fixtures.leftPan])
        #expect(part.instrumentTable.map(\.time) == [0])
        #expect(work.instrumentIDs(playedBy: part) == [instrumentID])
    }

    @Test
    func copyNotesToNewParts_noNotes_addsNothing() throws {
        var work = StrandFixture.work()
        let original = work

        #expect(try work.copyNotesToNewParts([], from: StrandFixture.work(), movedBy: inPlace) == Work.CopiedNotes())
        #expect(work.partIDs == original.partIDs)
        #expect(work.content.body.noteIDs == original.content.body.noteIDs)
    }

    @Test
    func copyNotesToNewParts_patchTables_comeOnlyWithinTheWork() throws {
        var work = StrandFixture.work()
        let pianoID = StrandFixture.pianoID(work)
        let realizationID = try #require(work.realizations.first?.realizationID)
        let assignment = try makeAssignment(program: 1)

        work.modifyRealization(realizationID) { $0[pianoID][instrumentID: Fixtures.oboe] = assignment }

        var other = StrandFixture.work()
        let within = try work.copyNotesToNewParts(allNoteIDs(work), from: work, movedBy: inPlace)

        try other.copyNotesToNewParts(allNoteIDs(work), from: work, movedBy: inPlace)

        #expect(work.realization(realizationID)?[within.partIDs[0]][instrumentID: Fixtures.oboe] == assignment)
        #expect(work.realization(realizationID)?[pianoID][instrumentID: Fixtures.oboe] == assignment)
        #expect(other.realizations.allSatisfy { $0.partTables.isEmpty })
    }

    @Test
    func copyNotesToNewParts_refusals() throws {
        var work = emptyWork()
        let wall = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))
        let keyboard = Work(content: .empty(timeBasis: .score, pitchNotation: .keyboard))
        let noteID = NoteID()
        let wallOffset = DirectedDuration(duration: wallDuration(1), direction: .forward)

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try work.copyNotesToNewParts([], from: wall, movedBy: inPlace)
        }
        #expect(throws: Work.Error.timeBasisMismatch(expected: .wall)) {
            try work.copyNotesToNewParts([], from: wall, movedBy: wallOffset)
        }
        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.copyNotesToNewParts([], from: keyboard, movedBy: inPlace)
        }
        #expect(throws: Work.Error.unknownNoteID(noteID)) {
            try work.copyNotesToNewParts([noteID], from: StrandFixture.work(), movedBy: inPlace)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.copyNotesToNewParts([], from: work, movedBy: inPlace)
        }
    }

    @Test
    func copyNotesToNewParts_rendersAsTheOriginal() throws {
        for source in try [StrandFixture.work(), WorkGoldenFixture.standardScoreWork(), renderingWork([muffledHarpPart()])] {
            guard case let .standardScore(_, tempoMap, meterTable, keyTable) = source.content.cases
            else { continue }

            var work = Work(content: .standardScore([], tempoMap, meterTable, keyTable),
                            interpretationRules: source.interpretationRules)

            try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: inPlace)

            let rendering = try work.rendered()
            let sourceRendering = try source.rendered()
            let notes = try renderedStrandNotes(rendering)
            let sourceNotes = try renderedStrandNotes(sourceRendering)
            let played = try heardNotes(rendering.work)
            let sourcePlayed = try heardNotes(sourceRendering.work)

            #expect(notes == sourceNotes)
            #expect(played == sourcePlayed)
        }
    }

    @Test
    func copyNotesToNewParts_scoreOffsetIntoAWallWork_throws() {
        var wall = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))

        #expect(throws: Work.Error.timeBasisMismatch(expected: .score)) {
            try wall.copyNotesToNewParts([], from: StrandFixture.work(), movedBy: inPlace)
        }
    }

    @Test
    func copyNotesToNewParts_wallTime() throws {
        let source = try WorkGoldenFixture.standardWallWork()
        var work = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))
        let offset = DirectedDuration(duration: wallDuration(500), direction: .forward)
        let copied = try work.copyNotesToNewParts(allNoteIDs(source), from: source, movedBy: offset)
        let part = try #require(work.part(copied.partIDs[0], as: Part<WallTime, Pitch>.self))

        #expect(part.strands[0].noteTable.map(\.attack) == [500, 1_500, 2_500].map(wallTime))
        #expect(part.instrumentTable.map(\.time) == [0, 2_500].map(wallTime))
        #expect(part.pedals[.sustain]?.map(\.time) == [500, 3_500].map(wallTime))
        #expect(part.markTable.map(\.time) == [wallTime(2_500)])
    }
}
