// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkConvertPitchesTests {
}

// MARK: -

extension WorkConvertPitchesTests {
    @Test
    func convertPitches_anUnconvertibleGracePitchDropsOnlyItsFigure() throws {
        var table = ScoreNotes()

        try table.insert(attack: 0,
                         duration: 1,
                         pitch: .c4,
                         ornamentation: .init(graceBefore: graceFigure([.d5]), fermata: Fermata()))

        let converted = try #require(Work.convertPitches(in: table,
                                                         using: { $0.map { $0 == .d5 ? nil : $0 } },
                                                         dropsUnconvertibleNotes: true))
        let note = try #require(converted.first)

        #expect(note.startPitch == .c4)
        #expect(note.ornamentation?.graceBefore == nil)
        #expect(note.ornamentation?.fermata == Fermata())
    }

    @Test
    func convertPitches_anUnconvertibleGracePitchFailsWithoutDropping() throws {
        var table = ScoreNotes()

        try table.insert(attack: 0,
                         duration: 1,
                         pitch: .c4,
                         ornamentation: .init(graceBefore: graceFigure([.d5])))

        #expect(Work.convertPitches(in: table,
                                    using: { $0.map { $0 == .d5 ? nil : $0 } },
                                    dropsUnconvertibleNotes: false) == nil)
    }

    @Test
    func convertPitches_anUnconvertibleMainPitchDropsTheNote() throws {
        var table = ScoreNotes()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        let converted = try #require(Work.convertPitches(in: table,
                                                         using: { $0.map { $0 == .c4 ? nil : $0 } },
                                                         dropsUnconvertibleNotes: true))

        #expect(converted.map(\.startPitch) == [.e4])
    }

    @Test
    func convertPitches_anUnconvertibleMainPitchFailsWithoutDropping() {
        var table = ScoreNotes()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        #expect(Work.convertPitches(in: table,
                                    using: { $0.map { _ -> Pitch? in nil } },
                                    dropsUnconvertibleNotes: false) == nil)
    }

    @Test
    func convertPitches_aPartnerOnTheWrongSideAfterConversionIsDropped() throws {
        var table = ScoreNotes()

        try table.insert(attack: 0, duration: 1, pitch: .c4, ornamentation: trillOrnamentation(written: .d4))

        //
        // The main note moves to E4, above its written partner D4.
        //
        let converted = try #require(Work.convertPitches(in: table,
                                                         using: { $0.map { $0 == .c4 ? .e4 : $0 } },
                                                         dropsUnconvertibleNotes: false))

        #expect(converted.first?.ornamentation?.ornament?.partner == .step(.above, written: nil))
    }

    @Test
    func convertPitches_convertsEverySlotAndKeepsTheRest() throws {
        var table = ScoreNotes()

        try table.insert(attack: 0,
                         duration: 1,
                         pitch: .c4,
                         extras: sampleExtras("x"),
                         ornamentation: .init(graceBefore: graceFigure([.g4]),
                                              graceAfter: graceFigure([.c4]),
                                              ornament: ornament(.tremolo(.unmeasured), .pitches([.g4])),
                                              arpeggio: ScoreNotes.Arpeggio(group: 1)))

        let converted = try #require(Work.convertPitches(in: table,
                                                         using: { $0.map(swapCAndG) },
                                                         dropsUnconvertibleNotes: false))
        let note = try #require(converted.first)

        #expect(note.startPitch == .g4)
        #expect(note.extras == sampleExtras("x"))
        #expect(note.ornamentation?.graceBefore?.pitches == [.c4])
        #expect(note.ornamentation?.graceAfter?.pitches == [.g4])
        #expect(note.ornamentation?.ornament?.partner == .pitches([.c4]))
        #expect(note.ornamentation?.arpeggio == ScoreNotes.Arpeggio(group: 1))
    }

    @Test
    func convertPitches_dropsNotesWithoutMovingTheRest() {
        var first = ScoreNotes()
        var second = ScoreNotes()
        var third = ScoreNotes()

        first.insert(attack: 0, duration: 1, pitch: .c4)
        second.insert(attack: 0, duration: 1, pitch: .c4)
        second.insert(attack: 1, duration: 1, pitch: .e4)
        third.insert(attack: 0, duration: 1, pitch: .g4)

        let converted = Work.convertPitches(in: [[first, second], [third]],
                                            using: { pitches, _ in pitches.map { $0 == .c4 ? nil : $0 } },
                                            dropsUnconvertibleNotes: true)

        #expect(converted.map { $0?.map { $0.map(\.startPitch) } } == [[[], [.e4]], [[.g4]]])
    }

    @Test
    func convertPitches_emptyTable() throws {
        let converted = try #require(Work.convertPitches(in: ScoreNotes(),
                                                         using: { $0 },
                                                         dropsUnconvertibleNotes: false))

        #expect(converted.isEmpty)
    }

    @Test
    func convertPitches_keepsNoteIDsOnlyWhenAsked() {
        var table = ScoreNotes()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        let kept = Work.convertPitches(in: [[table]],
                                       using: { pitches, _ in pitches },
                                       dropsUnconvertibleNotes: false,
                                       keepsNoteIDs: true)
        let fresh = Work.convertPitches(in: [[table]],
                                        using: { pitches, _ in pitches },
                                        dropsUnconvertibleNotes: false)
        let noteIDs = table.map(\.noteID)

        #expect(kept[0]?[0].map(\.noteID) == noteIDs)
        #expect(fresh[0]?[0].count == 2)
        #expect(fresh[0]?[0].contains { noteIDs.contains($0.noteID) } == false)
    }

    @Test
    func convertPitches_ordersPitchesAcrossParts() {
        var first = ScoreNotes()
        var second = ScoreNotes()
        var third = ScoreNotes()
        var passedContexts: [NoteContext] = []
        var passedPitches: [Pitch] = []

        first.insert(attack: 0, duration: 1, pitch: .g4)
        first.insert(attack: 1, duration: 1, pitch: .c4)
        second.insert(attack: 0, duration: 2, startPitch: .e4, endPitch: .f4)
        third.insert(attack: 0, duration: 3, pitch: .c4)
        third.insert(attack: 1, duration: 3, pitch: .c4)

        _ = Work.convertPitches(in: [[first, second], [third]],
                                using: { pitches, contexts in
                                    passedContexts = contexts
                                    passedPitches = pitches

                                    return pitches
                                },
                                dropsUnconvertibleNotes: false)

        //
        // Both pitches of the portamento sound with its note, and the tie at 1 goes to the
        // earlier part.
        //
        #expect(passedPitches == [.c4, .e4, .f4, .g4, .c4, .c4])
        #expect(passedContexts == [NoteContext(attack: 0, duration: 3, part: 1),
                                   NoteContext(attack: 0, duration: 2, part: 0),
                                   NoteContext(attack: 0, duration: 2, part: 0),
                                   NoteContext(attack: 0, duration: 1, part: 0),
                                   NoteContext(attack: 1, duration: 1, part: 0),
                                   NoteContext(attack: 1, duration: 3, part: 1)])
    }

    @Test
    func convertPitches_passesPitchesInPerformanceOrder() throws {
        var table = ScoreNotes()
        var passed: [Pitch] = []

        table.insert(attack: 1, duration: 1, startPitch: .e4, endPitch: .f4)
        try table.insert(attack: 0,
                         duration: 1,
                         pitch: .g4,
                         ornamentation: .init(graceBefore: graceFigure([.d5]),
                                              graceAfter: graceFigure([.a4]),
                                              ornament: ornament(.trill, .step(.above, written: .b4))))
        table.insert(attack: 0, duration: 1, pitch: .c4)

        _ = Work.convertPitches(in: table,
                                using: { pitches in passed = pitches; return pitches },
                                dropsUnconvertibleNotes: false)

        #expect(passed == [.c4, .d5, .g4, .b4, .a4, .e4, .f4])
    }

    @Test
    func convertPitches_passesWhenAndWhereEachPitchSounds() throws {
        var first = ScoreNotes()
        var second = NoteTable<WallTime, Pitch>()
        var passed: [NoteContext] = []

        try first.insert(attack: 1,
                         duration: 2,
                         pitch: .g4,
                         ornamentation: .init(graceBefore: graceFigure([.d5])))
        second.insert(attack: wallTime(1_000), duration: wallDuration(500), pitch: .c4)

        _ = Work.convertPitches(in: [[ScoreNotes()], [first]],
                                using: { pitches, contexts in passed = contexts; return pitches },
                                dropsUnconvertibleNotes: false)

        // The grace note goes with its main note.
        #expect(passed == Array(repeating: NoteContext(attack: 1, duration: 2, part: 1), count: 2))

        _ = Work.convertPitches(in: [[second]],
                                using: { pitches, contexts in passed = contexts; return pitches },
                                dropsUnconvertibleNotes: false)

        // Two seconds count as a whole note.
        #expect(passed == [NoteContext(attack: 0.5, duration: 0.25, part: 0)])
    }

    @Test
    func convertPitches_unconvertiblePitchFailsOnlyItsOwnPart() {
        var first = ScoreNotes()
        var second = ScoreNotes()

        first.insert(attack: 0, duration: 1, pitch: .c4)
        second.insert(attack: 0, duration: 1, pitch: .e4)

        let converted = Work.convertPitches(in: [[ScoreNotes(), first], [second], []],
                                            using: { pitches, _ in pitches.map { $0 == .c4 ? nil : $0 } },
                                            dropsUnconvertibleNotes: false)

        #expect(converted.map { $0?.count } == [nil, 1, 0])
        #expect(converted[1]?[0].map(\.startPitch) == [.e4])
    }
}
