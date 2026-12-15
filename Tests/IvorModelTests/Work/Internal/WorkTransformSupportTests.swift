// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkTransformSupportTests {
}

// MARK: -

extension WorkTransformSupportTests {
    @Test
    func carried_failure_throwsTempoMapTransformFailure() {
        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: 3, tempo: .default)

        do {
            _ = try Work.carried(tempoMap: tempoMap,
                                 applyTo: .all,
                                 kind: .augment) { (map: inout TempoMap) throws(TempoMap.Error) in
                try map.augment(by: Number(numerator: 1, denominator: 2))
            }

            Issue.record("Expected an error")
        } catch {
            guard case .tempoMapTransformFailure(kind: .augment, detail: _) = error
            else { Issue.record("Unexpected error: \(error)"); return }
        }
    }

    @Test
    func carried_keyTable_failure_throwsKeyTableTransformFailure() throws {
        let keyTable = try makeKeyTable([(0, 2)])

        #expect(throws: Work.Error.keyTableTransformFailure(kind: .augment,
                                                            detail: KeyTable<BeatTime>.Error.invalidAugmentationFactor(frac(1, 2)).message)) {
            try Work.carried(keyTable: keyTable,
                             applyTo: .all,
                             kind: .augment) { (table: inout KeyTable<BeatTime>) throws(KeyTable<BeatTime>.Error) in
                try table.augment(by: frac(1, 2))
            }
        }
    }

    @Test
    func carried_meterTable_failure_throwsMeterTableTransformFailure() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])

        do {
            _ = try Work.carried(meterTable: meterTable,
                                 applyTo: .all,
                                 kind: .augment) { (table: inout MeterTable) throws(MeterTable.Error) in
                try table.augment(by: frac(1, 2))
            }

            Issue.record("Expected an error")
        } catch {
            guard case .meterTableTransformFailure(kind: .augment, detail: _) = error
            else { Issue.record("Unexpected error: \(error)"); return }
        }
    }

    @Test
    func carried_meterTable_withMeter_appliesTransform() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        let result = try Work.carried(meterTable: meterTable,
                                      applyTo: [.meter],
                                      kind: .augment) { (table: inout MeterTable) throws(MeterTable.Error) in
            try table.augment(by: 2)
        }

        #expect(result.map(\.meter) == [meter("3/2")])
    }

    @Test
    func carried_meterTable_withoutMeter_leavesTableUnchanged() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        let result = try Work.carried(meterTable: meterTable,
                                      applyTo: [.tempo, .dynamic],
                                      kind: .augment) { (table: inout MeterTable) throws(MeterTable.Error) in
            try table.augment(by: 2)
        }

        #expect(result == meterTable)
    }

    @Test
    func carried_withoutTempo_leavesMapUnchanged() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: 3, tempo: .default)

        let result = try Work.carried(tempoMap: tempoMap,
                                      applyTo: [.dynamic, .pan],
                                      kind: .augment) { (map: inout TempoMap) throws(TempoMap.Error) in
            try map.augment(by: 2, anchor: 0)
        }

        #expect(result.map(\.beatTime) == [3])
    }

    @Test
    func carried_withTempo_appliesTransform() throws {
        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: 3, tempo: .default)

        let result = try Work.carried(tempoMap: tempoMap,
                                      applyTo: [.tempo],
                                      kind: .augment) { (map: inout TempoMap) throws(TempoMap.Error) in
            try map.augment(by: 2, anchor: 0)
        }

        #expect(result.map(\.beatTime) == [6])
    }

    @Test
    func mapKeys_beat_replacesEveryKey() throws {
        var work = try makeKeyWork(makeKeyTable([(0, 2), (1, -1)]))

        try work.mapKeys { _ in key(0) }

        let keyTable = try #require(work.beatKeyTable)

        #expect(keyTable.map(\.key) == [key(0), key(0)])
    }

    @Test
    func mapKeys_lockedWorkThrows() throws {
        var work = try makeKeyWork(makeKeyTable([(0, 2)]))

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.mapKeys { $0 }
        }
    }

    @Test
    func mapKeys_wall_nilResultEmptiesTable() throws {
        var work = try makeWallKeyWork(makeWallKeyTable([(0, 2), (1_000, -1)]))

        try work.mapKeys { _ in nil }

        let keyTable = try #require(work.wallKeyTable)

        #expect(keyTable.isEmpty)
    }

    @Test
    func scaleRampDurations_leavesEntriesWithoutRamp() {
        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: 0, tempo: .default)
        tempoMap.insert(beatTime: 4, tempo: .default, extras: makeChannelExtras(1))

        Work.scaleRampDurations(in: &tempoMap, by: 2)

        #expect(tempoMap.map(\.extras) == [nil, makeChannelExtras(1)])
    }

    @Test
    func scaleRampDurations_scalesRampDuration() {
        var tempoMap = TempoMap()

        tempoMap.insert(beatTime: 0,
                        tempo: .default,
                        extras: Extras(elements: [Extra(name: Extra.rampDuration.name, values: [.double(4)])]))

        Work.scaleRampDurations(in: &tempoMap, by: 0.5)

        #expect(extraValues(.rampDuration, in: tempoMap.first?.extras) == [.double(2)])
    }

    @Test
    func transform_all_transformsEveryPartWhole() throws {
        var body = try makeStandardBeatBody([Part(name: "One"), Part(name: "Two")])
        var selections: [Work.PartSelection] = []

        try Work.transform(&body,
                           resolution: Work.Scope.all.resolved(in: body),
                           kind: .move) { (part: inout Part<BeatTime, Pitch>, selection) throws(Part<BeatTime, Pitch>.Error) in
            part.name = "Changed"
            selections.append(selection)
        }

        #expect(body.parts.map(\.name) == ["Changed", "Changed"])
        #expect(selections == [.whole, .whole])
    }

    @Test
    func transform_failure_wrapsErrorWithPartID() throws {
        let part = Part<BeatTime, Pitch>(name: "One")
        var body = try makeStandardBeatBody([part])

        do {
            try Work.transform(&body,
                               resolution: Work.Scope.all.resolved(in: body),
                               kind: .move) { (_: inout Part<BeatTime, Pitch>, _) throws(Part<BeatTime, Pitch>.Error) in
                throw .panMapFailure(.invalidAnchor)
            }

            Issue.record("Expected an error")
        } catch {
            #expect(error == .panMapTransformFailure(kind: .move,
                                                     partID: part.partID,
                                                     detail: PanMap<BeatTime>.Error.invalidAnchor.message))
        }
    }

    @Test
    func transform_someParts_leavesOthersInPlace() throws {
        let parts = [Part<BeatTime, Pitch>(name: "One"), Part<BeatTime, Pitch>(name: "Two")]
        var body = try makeStandardBeatBody(parts)

        try Work.transform(&body,
                           resolution: Work.Scope(parts: [parts[1].partID]).resolved(in: body),
                           kind: .move) { (part: inout Part<BeatTime, Pitch>, _) throws(Part<BeatTime, Pitch>.Error) in
            part.name = "Changed"
        }

        #expect(body.parts.map(\.name) == ["One", "Changed"])
        #expect(body.parts.map(\.partID) == parts.map(\.partID))
    }

    @Test
    func wrapped_dynamicMapFailure() {
        let partID = PartID()
        let underlying = DynamicMap<BeatTime>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.dynamicMapFailure(underlying),
                                 kind: .reverse,
                                 partID: partID)

        #expect(error == .dynamicMapTransformFailure(kind: .reverse, partID: partID, detail: underlying.message))
    }

    @Test
    func wrapped_harpMuffleTableFailure() {
        let partID = PartID()
        let underlying = HarpMuffleTable<BeatTime>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.harpMuffleTableFailure(underlying),
                                 kind: .augment,
                                 partID: partID)

        #expect(error == .harpMuffleTableTransformFailure(kind: .augment, partID: partID, detail: underlying.message))
    }

    @Test
    func wrapped_instrumentTableFailure() {
        let partID = PartID()
        let underlying = InstrumentTable<BeatTime>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.instrumentTableFailure(underlying),
                                 kind: .reverse,
                                 partID: partID)

        #expect(error == .instrumentTableTransformFailure(kind: .reverse, partID: partID, detail: underlying.message))
    }

    @Test
    func wrapped_markTableFailure() {
        let partID = PartID()
        let underlying = MarkTable<BeatTime>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.markTableFailure(underlying),
                                 kind: .diminish,
                                 partID: partID)

        #expect(error == .markTableTransformFailure(kind: .diminish, partID: partID, detail: underlying.message))
    }

    @Test
    func wrapped_noteTableFailure() {
        let partID = PartID()
        let underlying = NoteTable<BeatTime, Pitch>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.noteTableFailure(underlying),
                                 kind: .invert,
                                 partID: partID)

        #expect(error == .transformFailure(kind: .invert, partID: partID, detail: underlying.message))
    }

    @Test
    func wrapped_panMapFailure() {
        let partID = PartID()
        let underlying = PanMap<BeatTime>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.panMapFailure(underlying),
                                 kind: .move,
                                 partID: partID)

        #expect(error == .panMapTransformFailure(kind: .move, partID: partID, detail: underlying.message))
    }

    @Test
    func wrapped_pedalTableFailure() {
        let partID = PartID()
        let underlying = PedalTable<BeatTime>.Error.invalidAnchor

        let error = Work.wrapped(error: Part<BeatTime, Pitch>.Error.pedalTableFailure(.sustain, underlying),
                                 kind: .move,
                                 partID: partID)

        #expect(error == .pedalTableTransformFailure(kind: .move, partID: partID, pedal: .sustain, detail: underlying.message))
    }
}
