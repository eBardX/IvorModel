// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkInstrumentsTests {
}

// MARK: -

extension WorkInstrumentsTests {
    @Test
    func addInstrument() throws {
        var work = Work()
        let flute = try #require(Instrument(name: "Flute"))

        let fluteID = try work.addInstrument(flute)

        #expect(work.instruments.count == 2)
        #expect(work.instrument(fluteID) == flute)
        #expect(work.defaultInstrumentID != fluteID)
    }

    @Test
    func addInstrument_lockedWork_throws() throws {
        var work = Work()
        let flute = try #require(Instrument(name: "Flute"))

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.addInstrument(flute)
        }
        #expect(work.instruments.count == 1)
    }

    @Test
    func codable_rejectsDuplicateInstrumentID() throws {
        let work = makeInstrumentGapWork()
        var object = try workJSONObject(work)
        let pairs = try #require(object["instruments"] as? [Any])

        object["instruments"] = pairs + [pairs[0]]

        #expect(throws: DecodingError.self) {
            try decodeWork(fromJSONObject: object)
        }
    }

    @Test
    func codable_rejectsEmptyInstruments() throws {
        var object = try workJSONObject(Work())

        object["instruments"] = [Any]()

        #expect(throws: DecodingError.self) {
            try decodeWork(fromJSONObject: object)
        }
    }

    @Test
    func codable_rejectsUnknownDefault() throws {
        var object = try workJSONObject(Work())

        object["defaultInstrumentID"] = InstrumentID().stringValue

        #expect(throws: DecodingError.self) {
            try decodeWork(fromJSONObject: object)
        }
    }

    @Test
    func codable_rejectsUnknownInstrumentInRealization() throws {
        var work = Work()
        let realizationID = try #require(work.realizations.first?.realizationID)
        let assignment = try makeAssignment(program: 20)

        let defaultID = work.defaultInstrumentID

        work.modifyRealization(realizationID) { $0.defaults[instrumentID: defaultID] = assignment }

        var object = try workJSONObject(work)
        let replacement = try workJSONObject(Work())

        object["instruments"] = replacement["instruments"]
        object["defaultInstrumentID"] = replacement["defaultInstrumentID"]

        #expect(throws: DecodingError.self) {
            try decodeWork(fromJSONObject: object)
        }
    }

    @Test
    func codable_rejectsUnknownInstrumentInTable() throws {
        var object = try workJSONObject(makeInstrumentGapWork())
        let replacement = try workJSONObject(Work())

        object["instruments"] = replacement["instruments"]
        object["defaultInstrumentID"] = replacement["defaultInstrumentID"]

        #expect(throws: DecodingError.self) {
            try decodeWork(fromJSONObject: object)
        }
    }

    @Test
    func codable_roundTrip() throws {
        let work = makeInstrumentGapWork()
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.instruments == work.instruments)
        #expect(decoded.defaultInstrumentID == work.defaultInstrumentID)
        #expect(decoded.content.firstUnknownInstrumentID(in: Set(decoded.instruments.keys)) == nil)
    }

    @Test
    func defaultInstrument() {
        let work = makeInstrumentGapWork()

        #expect(work.defaultInstrument.name == "Vanilla")
        #expect(work.defaultInstrumentID == Fixtures.vanilla)
    }

    @Test
    func duplicated_keepsInstruments() {
        let work = makeInstrumentGapWork()
        let copy = work.duplicated()

        #expect(copy.instruments == work.instruments)
        #expect(copy.defaultInstrumentID == work.defaultInstrumentID)
    }

    @Test
    func init_defaultsToVanilla() {
        let work = Work()

        #expect(work.instruments.count == 1)
        #expect(work.instruments[work.defaultInstrumentID] == .vanilla)
    }

    @Test
    func init_givenInstrumentsWithoutDefault_addsVanilla() {
        let work = Work(instruments: makeInstruments("Flute"))

        #expect(work.instruments.count == 2)
        #expect(work.defaultInstrument == .vanilla)
        #expect(work.defaultInstrumentID != Fixtures.flute)
    }

    @Test
    func instrumentAtTime_readsStrandsOwnTable() {
        var part = Part<ScoreTime, Pitch>(name: "Piano")
        var ownTable = InstrumentTable<ScoreTime>()

        ownTable.insert(time: 0, instrumentID: instrumentID("Piano"))
        part.strands[0].instrumentTable = ownTable

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)
        let strand = part.strands[0]

        #expect(work.instrumentID(in: part, at: 0) == Fixtures.vanilla)
        #expect(work.instrumentID(in: part, strand: strand, at: 0) == instrumentID("Piano"))
    }

    @Test
    func instrumentAtTime_resolvesGapsAndNilEntries() throws {
        let work = makeInstrumentGapWork()
        let part = try firstScorePart(of: work)

        #expect(work.instrumentID(in: part, at: 0) == Fixtures.vanilla)
        #expect(work.instrumentID(in: part, at: 1) == Fixtures.flute)
        #expect(work.instrumentID(in: part, at: 2) == Fixtures.vanilla)
        #expect(work.instrumentID(in: part, at: 3) == Fixtures.oboe)
        #expect(work.instrument(in: part, at: 1).name == "Flute")
        #expect(work.instrument(in: part, at: 2).name == "Vanilla")
    }

    @Test
    func instrumentIDEqualTo() throws {
        let work = Work(instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)
        let flute = try #require(Instrument(name: "Flute"))
        let altoFlute = try #require(Instrument(name: "Flute",
                                                profile: Instrument.Profile(transposition: Instrument.Transposition(stringValue: "-P4"))))

        #expect(work.instrumentID(equalTo: flute) == Fixtures.flute)
        #expect(work.instrumentID(equalTo: .vanilla) == Fixtures.vanilla)
        #expect(work.instrumentID(equalTo: altoFlute) == nil)
        #expect(try work.instrumentID(equalTo: #require(Instrument(name: "Flute 1"))) == nil)
    }

    @Test
    func instrumentIDEqualTo_severalTakesFirstID() throws {
        let flute = try #require(Instrument(name: "Flute"))
        let work = Work(instruments: [Fixtures.flute: flute,
                                      Fixtures.oboe: flute,
                                      Fixtures.vanilla: .vanilla],
                        defaultInstrumentID: Fixtures.vanilla)

        #expect(work.instrumentID(equalTo: flute) == Fixtures.flute)
    }

    @Test
    func instrumentIDsPlayedByPart() throws {
        let work = makeInstrumentGapWork()

        #expect(try work.instrumentIDs(playedBy: firstScorePart(of: work)) == [Fixtures.vanilla, Fixtures.flute, Fixtures.oboe])
    }

    @Test
    func instrumentIDsPlayedByTable_noGap() {
        let work = makeInstrumentGapWork()
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: Fixtures.oboe)

        #expect(work.instrumentIDs(playedBy: table) == [Fixtures.oboe])
        #expect(work.instrumentIDs(playedBy: InstrumentTable<ScoreTime>()) == [Fixtures.vanilla])
    }

    @Test
    func modifyInstrument() throws {
        var work = makeInstrumentGapWork()

        let renamed = try work.modifyInstrument(Fixtures.flute) { $0.rename(to: "Flute 1") }

        #expect(renamed)
        #expect(work.instrument(Fixtures.flute)?.name == "Flute 1")
    }

    @Test
    func modifyInstrument_errors() {
        var work = makeInstrumentGapWork()
        let unknownID = InstrumentID()

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.modifyInstrument(unknownID) { _ in }
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyInstrument(Fixtures.flute) { _ = $0.rename(to: "Flute 1") }
        }
        #expect(work.instrument(Fixtures.flute)?.name == "Flute")
    }

    @Test
    func modifyPart_unknownInstrument_restores() throws {
        var work = makeInstrumentGapWork()
        let partID = work.partIDs[0]
        let unknownID = InstrumentID()

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.modifyPart(partID, as: Part<ScoreTime, Pitch>.self) { part in
                part.instrumentTable.insert(time: 5, instrumentID: unknownID)
            }
        }
        #expect(try firstScorePart(of: work).instrumentTable.count == 3)
    }

    @Test
    func modifyStrand_unknownInstrument_restores() throws {
        var work = makeInstrumentGapWork()
        let strandID = try firstScorePart(of: work).strandIDs[0]
        let unknownID = InstrumentID()

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.modifyStrand(strandID, as: Strand<ScoreTime, Pitch>.self) { strand in
                var table = InstrumentTable<ScoreTime>()

                table.insert(time: 0, instrumentID: unknownID)
                strand.instrumentTable = table
            }
        }
        #expect(try firstScorePart(of: work).strands[0].instrumentTable == nil)
    }

    @Test
    func partsByInstrument() throws {
        var work = makeInstrumentGapWork()
        let secondID = try work.addPart(name: "Second")

        #expect(work.partsByInstrument == [Fixtures.vanilla: [work.partIDs[0], secondID],
                                           Fixtures.flute: [work.partIDs[0]],
                                           Fixtures.oboe: [work.partIDs[0]]])
    }

    @Test
    func removeInstrument() throws {
        var work = makeInstrumentGapWork()
        let realizationID = try #require(work.realizations.first?.realizationID)
        let assignment = try makeAssignment(program: 20)

        work.modifyRealization(realizationID) { $0.defaults[instrumentID: instrumentID("Piano")] = assignment }

        try work.removeInstrument(instrumentID("Piano"))

        #expect(work.instrument(instrumentID("Piano")) == nil)
        #expect(work.realizations.first?.defaults.isEmpty == true)
    }

    @Test
    func removeInstrument_errors() {
        var work = makeInstrumentGapWork()
        let unknownID = InstrumentID()

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.removeInstrument(unknownID)
        }
        #expect(throws: Work.Error.defaultInstrumentNotRemovable(Fixtures.vanilla)) {
            try work.removeInstrument(Fixtures.vanilla)
        }
        #expect(throws: Work.Error.instrumentInUse(Fixtures.flute)) {
            try work.removeInstrument(Fixtures.flute)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.removeInstrument(instrumentID("Piano"))
        }
        #expect(work.instruments.count == Fixtures.instruments.count)
    }

    @Test
    func replaceContent_unknownInstrument_throws() throws {
        var work = Work()
        let unknownID = InstrumentID()
        var part = Part<ScoreTime, Pitch>(name: "Flute")

        part.instrumentTable.insert(time: 0, instrumentID: unknownID)

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.replaceContent(with: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        }
        #expect(work.partCount == 0)
    }

    @Test
    func replaceInstrument() throws {
        var work = makeInstrumentGapWork()
        let realizationID = try #require(work.realizations.first?.realizationID)
        let assignment = try makeAssignment(program: 20)

        work.modifyRealization(realizationID) { $0.defaults[instrumentID: Fixtures.flute] = assignment }

        try work.replaceInstrument(Fixtures.flute, with: Fixtures.oboe)

        let part = try firstScorePart(of: work)

        #expect(work.instrument(Fixtures.flute) == nil)
        #expect(part.instrumentTable.map(\.instrumentID) == [Fixtures.oboe, nil, Fixtures.oboe])
        #expect(work.realizations.first?.defaults.isEmpty == true)
    }

    @Test
    func replaceInstrument_errors() {
        var work = makeInstrumentGapWork()
        let unknownID = InstrumentID()

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.replaceInstrument(unknownID, with: Fixtures.flute)
        }
        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.replaceInstrument(Fixtures.flute, with: unknownID)
        }
        #expect(throws: Work.Error.defaultInstrumentNotRemovable(Fixtures.vanilla)) {
            try work.replaceInstrument(Fixtures.vanilla, with: Fixtures.flute)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.replaceInstrument(Fixtures.flute, with: Fixtures.oboe)
        }
        #expect(work.instrument(Fixtures.flute) != nil)
    }

    @Test
    func replaceInstrument_reachesStrandTables() throws {
        var part = Part<ScoreTime, Pitch>(name: "Piano")
        var ownTable = InstrumentTable<ScoreTime>()

        ownTable.insert(time: 0, instrumentID: instrumentID("Piano"))
        part.strands[0].instrumentTable = ownTable

        var work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instruments: Fixtures.instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        try work.replaceInstrument(instrumentID("Piano"), with: instrumentID("Guitar"))

        #expect(try firstScorePart(of: work).strands[0].instrumentTable?.map(\.instrumentID) == [instrumentID("Guitar")])
    }

    @Test
    func replaceInstrument_withItself_changesNothing() throws {
        var work = makeInstrumentGapWork()

        try work.replaceInstrument(Fixtures.flute, with: Fixtures.flute)

        #expect(work.instrument(Fixtures.flute) != nil)
        #expect(try firstScorePart(of: work).instrumentTable.map(\.instrumentID) == [Fixtures.flute, nil, Fixtures.oboe])
    }

    @Test
    func replaceRealizations_dropsAssignmentsForUnknownInstruments() throws {
        var work = Work()
        let assignment = try makeAssignment(program: 20)
        let realization = Realization(defaults: PatchTable([InstrumentID(): assignment,
                                                            work.defaultInstrumentID: assignment]))

        try work.replaceRealizations(with: [realization])

        #expect(work.realizations.first?.defaults.instrumentIDs == [work.defaultInstrumentID])
    }

    @Test
    func resolvedInstrumentID() {
        let work = makeInstrumentGapWork()

        #expect(work.resolvedInstrumentID(nil) == Fixtures.vanilla)
        #expect(work.resolvedInstrumentID(Fixtures.flute) == Fixtures.flute)
    }

    @Test
    func setDefaultInstrument() throws {
        var work = makeInstrumentGapWork()

        try work.setDefaultInstrument(Fixtures.flute)

        #expect(work.defaultInstrumentID == Fixtures.flute)
        #expect(try work.instrumentID(in: firstScorePart(of: work), at: 0) == Fixtures.flute)
    }

    @Test
    func setDefaultInstrument_errors() {
        var work = makeInstrumentGapWork()
        let unknownID = InstrumentID()

        #expect(throws: Work.Error.unknownInstrumentID(unknownID)) {
            try work.setDefaultInstrument(unknownID)
        }

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.setDefaultInstrument(Fixtures.flute)
        }
        #expect(work.defaultInstrumentID == Fixtures.vanilla)
    }

    @Test
    func transpositionAtTime() throws {
        let clarinet = try #require(Instrument(name: "Clarinet",
                                               profile: Instrument.Profile(transposition: Instrument.Transposition(stringValue: "-M2"))))
        var instruments = Fixtures.instruments
        var part = Part<ScoreTime, Pitch>(name: "Winds")
        var strandTable = InstrumentTable<ScoreTime>()

        instruments[instrumentID("Clarinet")] = clarinet
        part.instrumentTable.insert(time: 1, instrumentID: instrumentID("Clarinet"))
        strandTable.insert(time: 0, instrumentID: instrumentID("Clarinet"))
        part.strands[0].instrumentTable = strandTable

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        instruments: instruments,
                        defaultInstrumentID: Fixtures.vanilla)

        #expect(work.transposition(in: part, at: 0) == nil)
        #expect(work.transposition(in: part, at: 1) == clarinet.profile.transposition)
        #expect(work.transposition(in: part, strand: part.strands[0], at: 0) == clarinet.profile.transposition)
    }
}
