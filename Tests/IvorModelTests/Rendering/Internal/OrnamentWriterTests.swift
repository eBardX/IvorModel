// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct OrnamentWriterTests {
}

// MARK: -

extension OrnamentWriterTests {
    private typealias Moment = Renderer<ScoreTime, Pitch>.Moment

    @Test
    func init_aFigureIsWrittenOutAtItsMoment() throws {
        let graced = try ScoreNotes.Ornamentation(graceBefore: graceBeforeTheBeat())
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .d4, graced)])])
        let writer = OrnamentWriter(renderer: renderer, noteIDs: [renderer.sources[1].noteID])

        #expect(writer.moments == [Moment(part: 0, time: frac(1, 4))])
        #expect(writer.ornaments.isEmpty)
        #expect(writer.renderer.ends == [frac(15, 64), frac(1, 2)])
    }

    @Test
    func init_onlyTheChosenOrnamentIsWrittenOut() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, measuredTremolo()),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .d4, measuredTremolo())])])
        let writer = OrnamentWriter(renderer: renderer, noteIDs: [renderer.sources[1].noteID])

        #expect(writer.moments.isEmpty)
        #expect(writer.ornaments == [1])
    }

    //
    // The E4 is chosen. The C4's tied grace note lends it a span its tremolo wouldn't fill, so that
    // is written out too. (A chord's notes are in order from the highest.)
    //
    @Test
    func init_takesInAnOrnamentAfterATiedFigure() throws {
        let tied = try ScoreNotes.Ornamentation(graceBefore: graceFigure([.c4], isTiedToMainNote: true),
                                                ornament: measuredTremolo().ornament)
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .e4, ScoreNotes.Ornamentation(graceBefore: graceFigure([.f4]))),
                                                        WrittenNote(0, frac(1, 4), .c4, tied)])])
        let writer = OrnamentWriter(renderer: renderer, noteIDs: [renderer.sources[0].noteID])

        #expect(writer.moments == [Moment(part: 0, time: 0)])
        #expect(writer.ornaments == [1])
    }

    @Test
    func replacements_aFigureThatStaysIsKeptOnTheNote() throws {
        let graced = try ScoreNotes.Ornamentation(graceBefore: graceBeforeTheBeat())
        let staying = try graceFigure([.e4])
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, ScoreNotes.Ornamentation(graceBefore: staying)),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .d4, graced)])])
        let replacements = OrnamentWriter(renderer: renderer, noteIDs: [renderer.sources[1].noteID]).replacements()
        let first = try #require(replacements.first)

        #expect(replacements.map(\.source.noteID) == renderer.sources.map(\.noteID))
        #expect(first.notes.map(\.ornamentation) == [ScoreNotes.Ornamentation(graceBefore: staying)])
        #expect(plainNotes(first.notes.map(\.rendered)) == [RenderedNote(0, frac(15, 64), .c4)])
    }

    @Test
    func replacements_ofAPlainNoteAreNone() throws {
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4),
                                                        WrittenNote(frac(1, 4), frac(1, 4), .d4, measuredTremolo())])])

        #expect(OrnamentWriter(renderer: renderer, noteIDs: [renderer.sources[0].noteID]).replacements().isEmpty)
    }

    @Test
    func replacements_theFirstNoteOnTheMainPitchKeepsTheID() throws {
        let ornamentation = try ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4]),
                                                         ornament: measuredTremolo().ornament)
        let renderer = try makeRenderer([renderingPart([WrittenNote(0, frac(1, 4), .c4, ornamentation)])])
        let noteID = renderer.sources[0].noteID
        let replacements = OrnamentWriter(renderer: renderer, noteIDs: [noteID]).replacements()
        let notes = try #require(replacements.first).notes
        let kept = notes.filter { $0.noteID == noteID }

        #expect(replacements.count == 1)
        #expect(Set(notes.map(\.noteID)).count == notes.count)
        #expect(notes.filter { !$0.isMainPitch }.map(\.rendered.startPitch) == [.d4])
        #expect(notes.allSatisfy { $0.ornamentation == nil })
        #expect(kept.map(\.isMainPitch) == [true])
        #expect(kept.map(\.rendered.start) == [frac(1, 8)])
    }
}
