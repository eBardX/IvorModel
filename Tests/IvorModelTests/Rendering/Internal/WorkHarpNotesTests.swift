// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkHarpNotesTests {
}

// MARK: -

extension WorkHarpNotesTests {
    @Test
    func harpNoteIDs_areOnlyTheHarpStrands() throws {
        let work = try harpAndViolinWork()
        let part = try firstScorePart(of: work)

        #expect(work.harpNoteIDs(in: [part]) == Set(part.strands[0].noteTable.map(\.noteID)))
    }

    @Test
    func harpNoteIDs_notInStandardPitch_areNone() throws {
        let work = try harpWork(chordNotes([.c4, .e4, .g4]))
        let converted = try #require(try work.convert(timeBasis: .score, pitchNotation: .keyboard))

        #expect(work.harpNoteIDs(partID: work.partIDs[0]).count == 3)
        #expect(converted.harpNoteIDs(partID: converted.partIDs[0]).isEmpty)
    }

    @Test
    func harpNoteTest_partThatIsNotAHarp_isNil() throws {
        let part = try renderingPart(chordNotes([.c4, .e4, .g4]))

        #expect(renderingWork([part]).harpNoteTest(for: part) == nil)
    }

    @Test
    func harpNoteTest_partWithOnlyMuffles_isAHarp() throws {
        var part = try renderingPart(chordNotes([.c4]))

        part.harpMuffles = muffleTable()

        let isHarpNote = try #require(renderingWork([part]).harpNoteTest(for: part))

        #expect(isHarpNote(part.strands[0], 0))
    }

    @Test
    func rendered_rolledOnAPedalChange_stillRings() throws {
        //
        // The change to C♯ is on the chord's beat, so it's in place for every note of the roll, and
        // the strings ring for their whole time after it: 4 seconds for C♯4, a whole note, and 2 for
        // the others.
        //
        let work = try harpWork([WrittenNote(1, frac(1, 4), "C♯4"),
                                 WrittenNote(1, frac(1, 4), .e4),
                                 WrittenNote(1, frac(1, 4), .g4)],
                                entries: [(0, ""), (1, "C♯")])
        let rendered = try work.rendered(options: RenderingOptions(letsHarpStringsRing: true,
                                                                   rollsHarpChords: true)).work
        let part = try #require(rendered.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))
        let lengths = Dictionary(uniqueKeysWithValues: part.strands[0].noteTable.map { ($0.startPitch, $0.release.number - $0.attack.number) })

        #expect(Set(part.strands[0].noteTable.map(\.attack.number)).count == 3)
        #expect(isClose(lengths["C♯4"] ?? 0, 1))
        #expect(isClose(lengths[.e4] ?? 0, frac(1, 2)))
        #expect(isClose(lengths[.g4] ?? 0, frac(1, 2)))
    }

    @Test
    func rendered_rollsNothingUnlessAsked() throws {
        let work = try harpWork(chordNotes([.c4, .e4, .g4]))
        let part = try #require(work.rendered().work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self))

        #expect(Set(part.strands[0].noteTable.map(\.attack.number)) == [0])
    }

    @Test
    func rendered_rollsOnlyTheHarpStrandsChords() throws {
        //
        // The violin's chord, in a strand of its own, stays flat.
        //
        let work = try harpAndViolinWork()
        let rendered = try work.rendered(options: RenderingOptions(rollsHarpChords: true)).work
        let part = try #require(rendered.part(rendered.partIDs[0], as: Part<ScoreTime, Pitch>.self))

        #expect(Set(part.strands[0].noteTable.map(\.attack.number)).count == 3)
        #expect(Set(part.strands[1].noteTable.map(\.attack.number)) == [0])
    }
}
