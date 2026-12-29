// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers

//
// Instruments and works shared by the change time suite.
//
enum ChangeTimeFixture {

    // MARK: Internal Type Properties

    static let flute = InstrumentID()
    static let instruments: [InstrumentID: Instrument] = [flute: InstrumentCatalog.Entry.flute.instrument(),
                                                          piccolo: InstrumentCatalog.Entry.piccolo.instrument()]
    static let piccolo = InstrumentID()

    // MARK: Internal Type Methods

    static func isChangeTime(_ kind: Work.PlayabilityIssue.Kind) -> Bool {
        if case .tooLittleChangeTime = kind { true } else { false }
    }

    //
    // The kinds of the change time issues of the work these arguments make (see `work`).
    //
    static func kinds(_ notes: [WrittenNote],
                      changeAt time: Number,
                      changeTime: PositiveDuration<WallDuration>? = nil,
                      instruments: [InstrumentID: Instrument] = instruments) throws -> [Work.PlayabilityIssue.Kind] {
        try kinds(work(notes, changeAt: time, changeTime: changeTime, instruments: instruments))
    }

    static func kinds(_ parts: [Part<ScoreTime, Pitch>],
                      instruments: [InstrumentID: Instrument] = instruments) throws -> [Work.PlayabilityIssue.Kind] {
        try kinds(work(parts, instruments: instruments))
    }

    //
    // The kinds of a work's change time issues.
    //
    static func kinds(_ work: Work) throws -> [Work.PlayabilityIssue.Kind] {
        try work.playabilityIssues().map(\.kind).filter(isChangeTime)
    }

    //
    // A one-part work that goes from the flute to the piccolo at `time` whole notes.
    //
    static func work(_ notes: [WrittenNote],
                     changeAt time: Number,
                     tempo: UInt = 60,
                     changeTime: PositiveDuration<WallDuration>? = nil,
                     instruments: [InstrumentID: Instrument] = instruments) throws -> Work {
        var part = try renderingPart(notes)

        part.instrumentTable.insert(time: 0, instrumentID: flute)
        part.instrumentTable.insert(time: scoreTime(time), instrumentID: piccolo)

        return work([part], tempo: tempo, changeTime: changeTime, instruments: instruments)
    }

    static func work(_ parts: [Part<ScoreTime, Pitch>],
                     tempo: UInt = 60,
                     changeTime: PositiveDuration<WallDuration>? = nil,
                     instruments: [InstrumentID: Instrument] = instruments) -> Work {
        Work(content: .standardScore(parts, TempoMap(defaultTempo: Tempo(tempo)), MeterTable(), KeyTable()),
             instrumentChangeTime: changeTime,
             instruments: instruments,
             defaultInstrumentID: flute)
    }
}
