// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// The change time check of `Work.playabilityIssues(context:)`. Works are at ♩ = 60 unless they say
// otherwise, so a whole note is four seconds, and a change needs five.
struct WorkChangeTimeIssuesTests {
}

// MARK: -

extension WorkChangeTimeIssuesTests {
    // A rest of one and a half whole notes is six seconds at ♩ = 60, but three at ♩ = 120.
    @Test(arguments: [(60, 0), (120, 1)])
    func change_dependsOnTheTempo(tempo: UInt,
                                  issueCount: Int) throws {
        let work = try ChangeTimeFixture.work([WrittenNote(0, frac(1, 2), "C5"), WrittenNote(2, 1, "C5")],
                                              changeAt: 2,
                                              tempo: tempo)

        #expect(try ChangeTimeFixture.kinds(work).count == issueCount)
    }

    @Test
    func change_exactlyLongEnough_atAnAwkwardTempo() throws {
        // At ♩ = 132, eleven quarter notes are exactly five seconds, but few note times are whole
        // microseconds.
        let work = try ChangeTimeFixture.work([WrittenNote(0, frac(1, 4), "C5"), WrittenNote(3, 1, "C5")],
                                              changeAt: 3,
                                              tempo: 132)

        #expect(try ChangeTimeFixture.kinds(work).isEmpty)
    }

    @Test
    func change_tooShort_givesOneWarningAtTheFirstNoteAfter() throws {
        let work = try ChangeTimeFixture.work([WrittenNote(0, 1, "C5"), WrittenNote(2, 1, "C5"), WrittenNote(2, 1, "E5"), WrittenNote(3, 1, "C5")],
                                              changeAt: 2)
        let issue = try #require(work.playabilityIssues().first { ChangeTimeFixture.isChangeTime($0.kind) })
        let part = try #require(work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))

        #expect(try ChangeTimeFixture.kinds(work) == [.tooLittleChangeTime(available: wallDuration(4_000), needed: positiveSeconds(5))])
        #expect(issue.severity == .warning)
        #expect(issue.time == .score(scoreTime(2)))
        #expect(issue.instrumentID == ChangeTimeFixture.piccolo)
        #expect(issue.strandID == part.strandIDs[0])
        #expect(issue.noteID == part.strands[0].noteTable.first { $0.attack == scoreTime(2) }?.noteID)
    }

    @Test
    func changeTime_ofTheNewInstrument_overridesTheWorks() throws {
        let notes = [WrittenNote(0, 1, "C5"), WrittenNote(2, 1, "C5")]
        var instruments = ChangeTimeFixture.instruments

        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 2, changeTime: positiveSeconds(4)).isEmpty)
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 2, changeTime: positiveSeconds(6))
            == [.tooLittleChangeTime(available: wallDuration(4_000), needed: positiveSeconds(6))])

        instruments[ChangeTimeFixture.piccolo]?.profile.changeTime = positiveSeconds(3)
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 2, changeTime: positiveSeconds(6), instruments: instruments).isEmpty)

        // The time to pick up the old instrument doesn't matter.
        instruments = ChangeTimeFixture.instruments
        instruments[ChangeTimeFixture.flute]?.profile.changeTime = positiveSeconds(3)
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 2, instruments: instruments).count == 1)
    }

    @Test
    func overlap_leavesNoTime() throws {
        let work = try ChangeTimeFixture.work([WrittenNote(0, 3, "C5"), WrittenNote(1, 1, "E5"), WrittenNote(2, 1, "C5")],
                                              changeAt: 2)

        #expect(try ChangeTimeFixture.kinds(work) == [.tooLittleChangeTime(available: wallDuration(0), needed: positiveSeconds(5))])
    }

    @Test
    func sameInstrument_fromOneLibraryEntry_isNotAChange() throws {
        let notes = [WrittenNote(0, 1, "C5"), WrittenNote(1, 1, "C5")]
        var flute = InstrumentCatalog.Entry.flute.instrument()
        var piccolo = InstrumentCatalog.Entry.piccolo.instrument()
        let fluteEntry = Instrument.LibraryEntry(libraryID: "library-1", definition: flute)
        let piccoloEntry = Instrument.LibraryEntry(libraryID: "library-2", definition: piccolo)

        flute.link(to: fluteEntry)
        piccolo.link(to: fluteEntry)
        #expect(try ChangeTimeFixture.kinds(notes,
                                            changeAt: 1,
                                            instruments: [ChangeTimeFixture.flute: flute,
                                                          ChangeTimeFixture.piccolo: piccolo]).isEmpty)

        piccolo.link(to: piccoloEntry)
        #expect(try ChangeTimeFixture.kinds(notes,
                                            changeAt: 1,
                                            instruments: [ChangeTimeFixture.flute: flute,
                                                          ChangeTimeFixture.piccolo: piccolo]).count == 1)
    }

    @Test
    func sameInstrument_isNotAChange() throws {
        let notes = [WrittenNote(0, 1, "C5"), WrittenNote(1, 1, "C5")]
        let entry = InstrumentCatalog.Entry.violin
        var library = entry.instrument()
        var instruments = ChangeTimeFixture.instruments

        library.profile.defaultProgram = nil

        // Another copy of the catalog's:
        instruments[ChangeTimeFixture.flute] = entry.instrument()
        instruments[ChangeTimeFixture.piccolo] = library
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 1, instruments: instruments).isEmpty)

        // A library copy of the catalog's:
        library.link(to: Instrument.LibraryEntry(libraryID: "library-1", definition: library))
        instruments[ChangeTimeFixture.piccolo] = library
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 1, instruments: instruments).isEmpty)
    }

    @Test
    func sameInstrument_keepsTheLatestRelease() throws {
        var instruments = ChangeTimeFixture.instruments
        let mutedFlute = InstrumentID()

        instruments[mutedFlute] = InstrumentCatalog.Entry.flute.instrument()

        var part = try renderingPart([WrittenNote(0, 3, "C5"), WrittenNote(1, frac(1, 4), "E5"), WrittenNote(4, 1, "C5")])

        part.instrumentTable.insert(time: 0, instrumentID: ChangeTimeFixture.flute)
        part.instrumentTable.insert(time: scoreTime(1), instrumentID: mutedFlute)
        part.instrumentTable.insert(time: scoreTime(4), instrumentID: ChangeTimeFixture.piccolo)

        #expect(try ChangeTimeFixture.kinds([part], instruments: instruments) == [.tooLittleChangeTime(available: wallDuration(4_000),
                                                                                                       needed: positiveSeconds(5))])
    }

    @Test
    func strands_withTheirOwnTables_areCheckedApart() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C5"), WrittenNote(2, 1, "C5")])
        var other = try renderingPart([WrittenNote(1, 1, "C5")]).strands[0]

        part.instrumentTable.insert(time: 0, instrumentID: ChangeTimeFixture.flute)

        // Following the part's table, on the flute throughout:
        part.strands.append(other)
        #expect(try ChangeTimeFixture.kinds([part]).isEmpty)

        // On the piccolo throughout, by its own table:
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: ChangeTimeFixture.piccolo)
        other.instrumentTable = table
        part.strands[1] = other
        #expect(try ChangeTimeFixture.kinds([part]).isEmpty)
    }

    @Test
    func unplayedInstrument_isNotAChange() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C5"), WrittenNote(2, 1, "C5")])

        part.instrumentTable.insert(time: 0, instrumentID: ChangeTimeFixture.flute)
        part.instrumentTable.insert(time: scoreTime(1), instrumentID: ChangeTimeFixture.piccolo)
        part.instrumentTable.insert(time: scoreTime(2), instrumentID: ChangeTimeFixture.flute)

        #expect(try ChangeTimeFixture.kinds([part]).isEmpty)
    }

    @Test
    func voice_needsNoTime() throws {
        let notes = [WrittenNote(0, 1, "C5"), WrittenNote(1, 1, "C5")]
        var instruments = ChangeTimeFixture.instruments

        instruments[ChangeTimeFixture.piccolo] = InstrumentCatalog.Entry.soprano.instrument()
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 1, instruments: instruments).isEmpty)

        instruments[ChangeTimeFixture.flute] = InstrumentCatalog.Entry.soprano.instrument()
        instruments[ChangeTimeFixture.piccolo] = InstrumentCatalog.Entry.piccolo.instrument()
        #expect(try ChangeTimeFixture.kinds(notes, changeAt: 1, instruments: instruments).count == 1)
    }

    @Test
    func withoutAFamily_isNotAChange() throws {
        var instruments = ChangeTimeFixture.instruments

        instruments[ChangeTimeFixture.piccolo] = .vanilla

        #expect(try ChangeTimeFixture.kinds([WrittenNote(0, 1, "C5"), WrittenNote(1, 1, "C5")], changeAt: 1, instruments: instruments).isEmpty)
    }
}
