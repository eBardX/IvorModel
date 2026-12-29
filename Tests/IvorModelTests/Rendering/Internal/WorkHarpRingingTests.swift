// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// Harp strings ringing in a rendered work, at ♩ = 60, so a whole note is 4 seconds. Times are in
// whole notes.
struct WorkHarpRingingTests {
}

// MARK: -

extension WorkHarpRingingTests {
    @Test
    func changeOfInstrument_ringsOnlyTheHarpNotes() throws {
        //
        // A harp to 1/2, then a violin on the same channel, whose C4 ends the harp's.
        //
        var part = try renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                      WrittenNote(frac(1, 2), frac(1, 4), .c4)])
        let harpID = InstrumentID()
        let violinID = InstrumentID()
        var harp = InstrumentCatalog.Entry.harp.instrument()

        harp.profile.isPedalHarp = true
        part.instrumentTable.insert(time: 0, instrumentID: harpID)
        part.instrumentTable.insert(time: scoreTime(frac(1, 2)), instrumentID: violinID)

        let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                        instruments: [harpID: harp,
                                      violinID: InstrumentCatalog.Entry.violin.instrument()],
                        defaultInstrumentID: violinID)
        let rendered = try work.rendered(options: RenderingOptions(letsHarpStringsRing: true))

        #expect(try ringingReleases(of: rendered.work)[.c4] == [frac(1, 2), frac(3, 4)])
    }

    @Test
    func enharmonicStringOnTheSameKey_endsTheRing() throws {
        //
        // E♯4 and F4 are two strings, but one key to a MIDI player.
        //
        let releases = try ringingReleases([WrittenNote(0, frac(1, 4), "E♯4"),
                                            WrittenNote(frac(1, 2), frac(1, 4), .f4)],
                                           entries: [(0, "E♯")])

        #expect(releases["E♯4"] == [frac(1, 2)])
    }

    @Test
    func gutAndNylonStrings_ringForTheirRegistersTime() throws {
        let releases = try ringingReleases([WrittenNote(0, frac(1, 8), .c4),
                                            WrittenNote(0, frac(1, 8), .d4),
                                            WrittenNote(0, frac(1, 8), .c6),
                                            WrittenNote(0, frac(1, 8), .d6)])

        #expect(releases[.c4] == [1])
        #expect(releases[.d4] == [frac(1, 2)])
        #expect(releases[.c6] == [frac(1, 2)])
        #expect(releases[.d6] == [frac(1, 4)])
    }

    @Test
    func keyboardWork_isLeftAlone() throws {
        let original = makeKeyboardScoreWork([60])
        var work = original

        try work.letHarpStringsRing()

        #expect(work == original)
    }

    @Test
    func longNote_isNeverShortened() throws {
        #expect(try ringingReleases([WrittenNote(0, 2, .c4)])[.c4] == [2])
    }

    @Test
    func muffle_endsTheRing() throws {
        var part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(0, frac(1, 4), .e3)],
                                entries: [(0, "")])

        part.harpMuffles.insert(time: scoreTime(frac(1, 2)), muffle: .strings([HarpString(.c4)]))

        let releases = try ringingReleases(part)

        #expect(releases[.c4] == [frac(1, 2)])
        #expect(releases[.e3] == [1])
    }

    @Test
    func notRequested_leavesTheNotesAlone() throws {
        let work = try harpWork([WrittenNote(0, frac(1, 4), .c4)])
        let rendered = try work.rendered()

        #expect(try ringingReleases(of: rendered.work)[.c4] == [frac(1, 4)])
    }

    @Test
    func partThatIsNotAHarp_isLeftAlone() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 4), .c4)])

        #expect(try ringingReleases(part)[.c4] == [frac(1, 4)])
    }

    @Test
    func pedalMoveOfAnotherLetter_doesNotEndTheRing() throws {
        let releases = try ringingReleases([WrittenNote(0, frac(1, 4), .c4)],
                                           entries: [(0, ""), (frac(1, 2), "F♯")])

        #expect(releases[.c4] == [1])
    }

    @Test
    func pedalMoveOfItsLetter_endsTheRing() throws {
        let releases = try ringingReleases([WrittenNote(0, frac(1, 4), .c4),
                                            WrittenNote(0, frac(1, 4), .d3)],
                                           entries: [(0, ""), (frac(1, 2), "C♯"), (frac(3, 4), "D♭")])

        #expect(releases[.c4] == [frac(1, 2)])
        #expect(releases[.d3] == [frac(3, 4)])
    }

    @Test
    func replayOfTheString_endsTheRing() throws {
        let releases = try ringingReleases([WrittenNote(0, frac(1, 4), .c4),
                                            WrittenNote(frac(1, 2), frac(1, 4), .c4),
                                            WrittenNote(frac(1, 2), frac(1, 4), .c5)])

        #expect(releases[.c4] == [frac(1, 2), frac(3, 2)])
        #expect(releases[.c5] == [1])
    }

    @Test
    func ringingNote_saysHowLongItWasHeld() throws {
        //
        // At ♩ = 120, a quarter note is held for half a second; the second C4 is held past its
        // ring time, so it doesn't ring on.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(1, 4, .c4)],
                                entries: [(0, "")])
        let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(120)), MeterTable(), KeyTable()))
        let rendered = try work.rendered(options: RenderingOptions(letsHarpStringsRing: true)).work
        let table = try #require(rendered.part(part.partID, as: Part<ScoreTime, Pitch>.self)).strands[0].noteTable

        #expect(table.map { extraValues(.heldSeconds, in: $0.extras) } == [[.double(0.5)], nil])
    }

    @Test
    func rules_ofThePartsPedalHarp() throws {
        var part = try harpPart([WrittenNote(0, frac(1, 4), .c4)],
                                entries: [(0, "")])
        var harp = InstrumentCatalog.Entry.harp.instrument()
        let harpID = InstrumentID()

        harp.profile.isPedalHarp = true
        harp.profile.harpPedalRules = HarpPedalRules(midLowRingTime: positiveSeconds(2))
        part.instrumentTable.insert(time: 0, instrumentID: harpID)

        let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                        instruments: [harpID: harp],
                        defaultInstrumentID: harpID)
        let rendered = try work.rendered(options: RenderingOptions(letsHarpStringsRing: true))

        #expect(try ringingReleases(of: rendered.work)[.c4] == [frac(1, 2)])
    }

    @Test
    func standardPartPlayingAPedalHarp_ringsWithoutAnyEntries() throws {
        var part = try renderingPart([WrittenNote(0, frac(1, 4), .c4)])
        let harpID = InstrumentID()
        var harp = InstrumentCatalog.Entry.harp.instrument()

        harp.profile.isPedalHarp = true
        part.instrumentTable.insert(time: 0, instrumentID: harpID)

        let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                        instruments: [harpID: harp],
                        defaultInstrumentID: harpID)
        let rendered = try work.rendered(options: RenderingOptions(letsHarpStringsRing: true))

        #expect(try ringingReleases(of: rendered.work)[.c4] == [1])
    }

    @Test
    func strandOfAnotherInstrument_isLeftAlone() throws {
        //
        // The violin's E3 has a channel of its own, so it doesn't end the harp's.
        //
        var part = try renderingStrandedPart([[WrittenNote(0, frac(1, 4), .c4),
                                               WrittenNote(frac(1, 2), frac(1, 4), .e3)],
                                              [WrittenNote(0, frac(1, 4), .e3)]])
        let harpID = InstrumentID()
        let violinID = InstrumentID()
        var harp = InstrumentCatalog.Entry.harp.instrument()
        var harpTable = InstrumentTable<ScoreTime>()

        harp.profile.isPedalHarp = true
        harpTable.insert(time: 0, instrumentID: harpID)
        part.instrumentTable.insert(time: 0, instrumentID: violinID)
        part.strands[1].instrumentTable = harpTable

        let work = Work(content: .standardScore([part], TempoMap(defaultTempo: Tempo(60)), MeterTable(), KeyTable()),
                        instruments: [harpID: harp,
                                      violinID: InstrumentCatalog.Entry.violin.instrument()],
                        defaultInstrumentID: violinID)
        let releases = try ringingReleases(of: work.rendered(options: RenderingOptions(letsHarpStringsRing: true)).work)

        #expect(releases[.c4] == [frac(1, 4)])
        #expect(releases[.e3] == [1, frac(3, 4)])
    }

    @Test
    func tempo_ringTimeIsInSeconds() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4)],
                                entries: [(0, "")])

        #expect(try ringingReleases(part, tempo: 120)[.c4] == [2])
    }

    @Test
    func wallWork_ringsInItsOwnSeconds() throws {
        var table = NoteTable<WallTime, Pitch>()

        try table.insert(attack: .zero, duration: #require(WallDuration(numberValue: 1)), pitch: .c4)

        var part = Part<WallTime, Pitch>(name: "Harp", noteTable: table)

        part.harpPedals.insert(time: .zero, pedals: .allNatural)

        let work = Work(content: .standardWall([part], KeyTable()))
        let rendered = try work.rendered(options: RenderingOptions(letsHarpStringsRing: true))
        let notes = try #require(rendered.work.part(part.partID, as: Part<WallTime, Pitch>.self)).strands[0].noteTable

        #expect(notes.map { $0.release.numberValue } == [4])
    }

    @Test
    func wireString_ringsForTheWireRingTime() throws {
        #expect(try ringingReleases([WrittenNote(0, frac(1, 4), .f2)])[.f2] == [frac(11, 4)])
    }
}
