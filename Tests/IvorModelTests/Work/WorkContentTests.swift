// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkContentTests {
}

// MARK: -

extension WorkContentTests {
    @Test
    func codable_beat() throws {
        let original: Work.Content = .standardBeat([Part<BeatTime, Pitch>(name: "Piano")],
                                                   TempoMap(),
                                                   MeterTable(),
                                                   KeyTable())
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Work.Content.self,
                                               from: data)

        #expect(decoded.pitchNotation == original.pitchNotation)
        #expect(decoded.timeBasis == original.timeBasis)
    }

    @Test
    func codable_wall() throws {
        let original: Work.Content = .standardWall([Part<WallTime, Pitch>(name: "Piano")], KeyTable())
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Work.Content.self,
                                               from: data)

        #expect(decoded.pitchNotation == original.pitchNotation)
        #expect(decoded.timeBasis == original.timeBasis)
    }

    @Test
    func content_codable_roundTripsKeyTable() throws {
        var table = try makeKeyTable([(0, 2)])

        try table.insert(time: 4, key: key(-3), extras: sampleExtras("minor"))

        let content = Work.Content.keyboardBeat([], TempoMap(), MeterTable(), table)
        let decoded = try JSONDecoder().decode(Work.Content.self, from: JSONEncoder().encode(content))

        guard case let .keyboardBeat(_, _, _, decodedTable) = decoded.cases
        else { Issue.record("not keyboard beat"); return }

        #expect(decodedTable == table)
    }

    @Test
    func content_codable_roundTripsNonEmptyTable() throws {
        let meterTable = try makeMeterTable([(0, "3/4"), (frac(7, 4), "2+2+3/8")],
                                            pickup: frac(1, 4))
        let content = Work.Content.standardBeat([], TempoMap(), meterTable, KeyTable())
        let data = try JSONEncoder().encode(content)
        let decoded = try JSONDecoder().decode(Work.Content.self, from: data)

        guard case let .standardBeat(_, _, decodedTable, _) = decoded.cases
        else { Issue.record("not standard beat"); return }

        #expect(decodedTable == meterTable)
        #expect(decodedTable.pickup == beats(frac(1, 4)))
    }

    @Test
    func content_codable_roundTripsWallKeyTable() throws {
        let table = try makeWallKeyTable([(0, 2), (1_500, -3)])
        let content = Work.Content.standardWall([], table)
        let decoded = try JSONDecoder().decode(Work.Content.self, from: JSONEncoder().encode(content))

        guard case let .standardWall(_, decodedTable) = decoded.cases
        else { Issue.record("not standard wall"); return }

        #expect(decodedTable == table)
    }

    @Test
    func content_decode_wallWithoutKeyTable_fails() throws {
        let content = Work.Content.absoluteWall([], KeyTable())
        let data = try JSONEncoder().encode(content)
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object.removeValue(forKey: "keyTable") != nil)

        let stripped = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.Content.self, from: stripped)
        }
    }

    @Test
    func content_decode_withoutKeyTable_fails() throws {
        let content = Work.Content.standardBeat([], TempoMap(), MeterTable(), KeyTable())
        let data = try JSONEncoder().encode(content)
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["keyTable"] = nil

        let stripped = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.Content.self, from: stripped)
        }
    }

    @Test
    func content_decode_withoutMeterTable_fails() throws {
        let content = try Work.Content.keyboardBeat([], TempoMap(), makeMeterTable([(0, "6/8")]), KeyTable())
        let data = try JSONEncoder().encode(content)
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object.removeValue(forKey: "meterTable") != nil)

        let stripped = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.Content.self, from: stripped)
        }
    }

    @Test
    func content_empty_beat_hasEmptyMeterTable() {
        for pitchNotation in [PitchNotation.absolute, .keyboard, .standard] {
            let work = Work(content: .empty(timeBasis: .beat, pitchNotation: pitchNotation))

            #expect(work.meterTable == MeterTable())
        }
    }

    @Test
    func content_empty_hasEmptyKeyTable() {
        guard case let .absoluteBeat(_, _, _, table) = Work.Content.empty(timeBasis: .beat, pitchNotation: .absolute).cases
        else { Issue.record("not absolute beat"); return }

        #expect(table.isEmpty)
    }

    @Test(arguments: [TimeBasis.beat, .wall],
          [PitchNotation.absolute, .keyboard, .standard])
    func empty(timeBasis: TimeBasis,
               pitchNotation: PitchNotation) {
        let work = Work(content: .empty(timeBasis: timeBasis,
                                        pitchNotation: pitchNotation))

        #expect(work.timeBasis == timeBasis)
        #expect(work.pitchNotation == pitchNotation)
        #expect(work.partCount == 0)
        #expect((work.tempoMap != nil) == (timeBasis == .beat))
    }

    @Test
    func empty_givesTheMatchingBody() {
        for timeBasis in [TimeBasis.beat, .wall] {
            for pitchNotation in [PitchNotation.absolute, .keyboard, .standard] {
                let content = Work.Content.empty(timeBasis: timeBasis,
                                                 pitchNotation: pitchNotation)

                #expect(content.timeBasis == timeBasis)
                #expect(content.pitchNotation == pitchNotation)
                #expect(content.body.partCount == 0)
            }
        }
    }

    @Test
    func pitchNotation_absolute() {
        let content: Work.Content = .absoluteWall([], KeyTable())

        #expect(content.pitchNotation == .absolute)
    }

    @Test
    func pitchNotation_keyboard() {
        let content: Work.Content = .keyboardWall([], KeyTable())

        #expect(content.pitchNotation == .keyboard)
    }

    @Test
    func pitchNotation_standard() {
        let content: Work.Content = .standardWall([], KeyTable())

        #expect(content.pitchNotation == .standard)
    }

    @Test
    func timeBasis_beat() {
        let content: Work.Content = .standardBeat([], TempoMap(), MeterTable(), KeyTable())

        #expect(content.timeBasis == .beat)
    }

    @Test
    func timeBasis_wall() {
        let content: Work.Content = .standardWall([], KeyTable())

        #expect(content.timeBasis == .wall)
    }
}
