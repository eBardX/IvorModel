// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

//
// Instruments, parts and works shared by the playability suites. Sounding ranges, through
// each catalog entry's transposition: the clarinet in B♭ D3–B♭6 (professional D3–G6, amateur
// D3–B♭5), the trombone E1–B♭1 and C2–F5, the tuba D1–G4, the piano A0–C8.
//
enum PlayabilityFixture {

    // MARK: Internal Type Properties

    static let clarinet = InstrumentID()
    static let guitar = InstrumentID()
    static let harp = InstrumentID()
    static let piano = InstrumentID()
    static let trombone = InstrumentID()
    static let tuba = InstrumentID()
    static let vanilla = InstrumentID()
    static let violin = InstrumentID()

    // MARK: Internal Type Methods

    //
    // The playability issues of a standard score-time work at ♩ = 60 of these parts, whose default
    // instrument is `defaultInstrumentID`.
    //
    static func issues(_ parts: [Part<ScoreTime, Pitch>],
                       defaultInstrumentID: InstrumentID = clarinet,
                       targetGrade: Instrument.TargetGrade = .professional,
                       context: Work.ConvertContext = .default) throws -> [Work.PlayabilityIssue] {
        try work(.standardScore(parts, TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                 defaultInstrumentID: defaultInstrumentID,
                 targetGrade: targetGrade).playabilityIssues(context: context)
    }

    //
    // A standard score part of these notes, written at these concert pitches, playing
    // `instrumentID` from time zero, or nothing (the work's default) if it's `nil`.
    //
    static func part(_ notes: [WrittenNote],
                     instrumentID: InstrumentID? = nil,
                     targetGrade: Instrument.TargetGrade? = nil) throws -> Part<ScoreTime, Pitch> {
        var part = try renderingPart(notes)

        if let instrumentID {
            part.instrumentTable.insert(time: 0,
                                        instrumentID: instrumentID)
        }

        part.targetGrade = targetGrade

        return part
    }

    //
    // A pedal table going down at each of these beats and up half a beat later.
    //
    static func pedalTable(downAt beats: [Int]) -> PedalTable<ScoreTime> {
        var table = PedalTable<ScoreTime>()

        for beat in beats {
            table.insert(time: scoreTime(Number(beat)), level: .down)
            table.insert(time: scoreTime(Number(beat) + frac(1, 2)), level: .up)
        }

        return table
    }

    static func work(_ content: Work.Content,
                     defaultInstrumentID: InstrumentID = clarinet,
                     targetGrade: Instrument.TargetGrade = .professional) -> Work {
        Work(content: content,
             targetGrade: targetGrade,
             instruments: instruments,
             defaultInstrumentID: defaultInstrumentID)
    }

    // MARK: Private Type Properties

    private static let instruments: [InstrumentID: Instrument] = [clarinet: InstrumentCatalog.Entry.clarinetInBFlat.instrument(),
                                                                  guitar: InstrumentCatalog.Entry.guitar.instrument(),
                                                                  harp: InstrumentCatalog.Entry.harp.instrument(),
                                                                  piano: InstrumentCatalog.Entry.piano.instrument(),
                                                                  trombone: InstrumentCatalog.Entry.trombone.instrument(),
                                                                  tuba: InstrumentCatalog.Entry.tuba.instrument(),
                                                                  vanilla: .vanilla,
                                                                  violin: InstrumentCatalog.Entry.violin.instrument()]
}
