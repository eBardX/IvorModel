// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// Tracing rendered notes back to the written notes they came from, at ♩ = 60. Times are in
// whole notes.
struct WorkTracedRenderingTests {
}

// MARK: -

extension WorkTracedRenderingTests {
    private typealias Ornamentation = ScoreNotes.Ornamentation

    private typealias PartSB = Part<ScoreTime, Pitch>

    @Test
    func fermataHold_movesHarpPedalsAndNotesAlike() throws {
        var part = try twoNotePart(Fermata())

        part.harpPedals.insert(time: 0, pedals: .allNatural)
        part.harpPedals.insert(time: scoreTime(frac(1, 2)), pedals: HarpPedalFixture.fSharp)

        let work = renderingWork([part])
        let traced = try work.tracedRendering(options: RenderingOptions(fermataMode: .stretchedNotes))
        let rendered = try #require(traced.rendering.work.part(part.partID, as: PartSB.self))
        let notes = try #require(traced.tracedNotes(partID: part.partID, as: PartSB.self))
        let dNote = try #require(notes.first { $0.note.startPitch == .d4 })

        //
        // The C4's normal fermata doubles its half note, so the D4 and the F♯ entry both move a
        // half later, to 1.
        //
        #expect(dNote.sourceNoteID == firstNoteID(of: .d4, in: part))
        #expect(dNote.note.attack == 1)
        #expect(rendered.harpPedals.map(\.time) == [0, dNote.note.attack])
    }

    @Test
    func graceFigure_notesTraceToTheMainNote() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(graceBefore: graceFigure([.d4, .e4]))),
                                      WrittenNote(frac(1, 2), frac(1, 2), .f4)])
        let notes = try tracedNotes(part)
        let main = firstNoteID(of: .c4, in: part)

        #expect(notes.map(\.note.startPitch).sorted() == [.c4, .d4, .e4, .f4])
        #expect(notes.filter { $0.note.startPitch != .f4 }.allSatisfy { $0.sourceNoteID == main })
        #expect(notes.first { $0.note.startPitch == .f4 }?.sourceNoteID == firstNoteID(of: .f4, in: part))
    }

    @Test
    func leadIn_movesHarpPedalsAndTracesTheRoll() throws {
        var part = try renderingPart([WrittenNote(0, frac(1, 4), .c4, Ornamentation(arpeggio: rollArpeggio(.lastOnBeat))),
                                      WrittenNote(0, frac(1, 4), .e4, Ornamentation(arpeggio: rollArpeggio(.lastOnBeat)))])

        part.harpPedals.insert(time: 0, pedals: .allNatural)

        let traced = try renderingWork([part]).tracedRendering()
        let rendered = try #require(traced.rendering.work.part(part.partID, as: PartSB.self))
        let notes = try #require(traced.tracedNotes(partID: part.partID, as: PartSB.self))

        //
        // The roll's first tone falls a thirty-second before the beat, so everything moves a
        // thirty-second later: the entry at 0 too, and the C4 now starts at 0, before it.
        //
        #expect(traced.rendering.leadIn == .score(scoreDuration(frac(1, 32))))
        #expect(rendered.harpPedals.map(\.time) == [scoreTime(frac(1, 32))])
        #expect(notes.first { $0.note.startPitch == .c4 }?.note.attack == 0)
    }

    @Test
    func rendered_isTheTracedRendering() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(graceBefore: graceFigure([.d4]))),
                                      WrittenNote(frac(1, 2), frac(1, 4), .e4, Ornamentation(ornament: fastTrill()))])
        let work = renderingWork([part])

        #expect(try renderedNotes(work.rendered()) == renderedNotes(work.tracedRendering().rendering))
    }

    @Test
    func rolledChord_eachToneTracesToItself() throws {
        let part = try renderingPart([.c4, .e4, .g4].map { WrittenNote(0, frac(1, 4), $0, rollOrnamentation()) })
        let notes = try tracedNotes(part)

        #expect(notes.count == 3)

        for note in notes {
            #expect(note.sourceNoteID == firstNoteID(of: note.note.startPitch, in: part))
        }
    }

    @Test
    func strands_eachNoteKeepsItsStrand() throws {
        let part = try renderingStrandedPart([[WrittenNote(0, frac(1, 4), .c5, Ornamentation(ornament: fastTrill()))],
                                              [WrittenNote(0, frac(1, 2), .c3)]])
        let notes = try tracedNotes(part)

        #expect(notes.filter { $0.strandID == part.strands[0].strandID }.map(\.note.startPitch) == [.c5, .d5, .c5])
        #expect(notes.filter { $0.strandID == part.strands[1].strandID }.map(\.note.startPitch) == [.c3])
    }

    @Test
    func tracedNotes_everyRenderedNoteIsTraced() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 2), .c4, Ornamentation(graceBefore: graceFigure([.d4, .e4]))),
                                      WrittenNote(frac(1, 2), frac(1, 4), .f4, Ornamentation(ornament: fastTrill()))])
        let traced = try renderingWork([part]).tracedRendering()
        let rendered = try #require(traced.rendering.work.part(part.partID, as: PartSB.self))

        #expect(traced.sourceNoteIDs.count == rendered.noteCount)
        #expect(traced.tracedNotes(partID: part.partID, as: PartSB.self)?.count == rendered.noteCount)
    }

    @Test
    func tracedNotes_unknownPartOrTypeIsNil() throws {
        let part = try twoNotePart()
        let traced = try renderingWork([part]).tracedRendering()

        #expect(traced.tracedNotes(partID: PartID(), as: PartSB.self) == nil)
        #expect(traced.tracedNotes(partID: part.partID, as: Part<WallTime, Pitch>.self) == nil)
    }

    @Test
    func trill_partnerNotesTraceToTheMainNote() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 4), .c4, Ornamentation(ornament: fastTrill())),
                                      WrittenNote(frac(1, 4), frac(1, 4), .e4)])
        let notes = try tracedNotes(part)
        let trill = notes.filter { $0.note.attack < scoreTime(frac(1, 4)) }

        #expect(trill.map(\.note.startPitch) == [.c4, .d4, .c4])
        #expect(trill.allSatisfy { $0.sourceNoteID == firstNoteID(of: .c4, in: part) })
        #expect(notes.last?.sourceNoteID == firstNoteID(of: .e4, in: part))
    }

    @Test
    func wall_graceNotesTraceToTheMainNote() throws {
        var table = NoteTable<WallTime, Pitch>()
        let event = try #require(NoteTable<WallTime, Pitch>.GraceFigure.Event(pitches: [.d4]))
        let figure = try #require(NoteTable<WallTime, Pitch>.GraceFigure(events: [event], isSlashed: true))

        try table.insert(attack: wallTime(0),
                         duration: wallDuration(1_000),
                         pitch: .c4,
                         ornamentation: .init(graceBefore: figure))

        let part = Part(name: "W", noteTable: table)
        let main = try #require(table.first?.noteID)
        let traced = try Work(content: .standardWall([part], KeyTable())).tracedRendering()
        let notes = try #require(traced.tracedNotes(partID: part.partID, as: Part<WallTime, Pitch>.self))

        #expect(notes.map(\.note.startPitch) == [.d4, .c4])
        #expect(notes.allSatisfy { $0.sourceNoteID == main })
    }
}
