// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkNoteArrivalsTests {
}

// MARK: -

extension WorkNoteArrivalsTests {
    private typealias Arrivals = Work.NoteArrivals<ScoreTime, Pitch>

    @Test
    func add_keepingNoteIDs_recordsNoCopies() throws {
        let source = try renderingPart([WrittenNote(0, 1, .c4)]).strands[0].noteTable
        var body = try makeStandardScoreBody([Part(name: "Flute")])
        var arrivals = Arrivals(body: body, destination: (part: 0, strand: 0))

        arrivals.add(source, renewingNoteIDs: false, regroupingPart: nil)
        arrivals.land(in: &body)

        #expect(arrivals.copies.isEmpty)
        #expect(body.parts[0].strands[0].noteTable.map(\.noteID) == source.map(\.noteID))
    }

    @Test
    func add_regroupingPart_givesEachSourcePartItsOwnGroup() throws {
        let destination = try renderingPart([WrittenNote(0, 1, .c4, rollOrnamentation(group: 1))])
        let first = try renderingPart([WrittenNote(1, 1, .e4, rollOrnamentation(group: 1))]).strands[0].noteTable
        let second = try renderingPart([WrittenNote(2, 1, .g4, rollOrnamentation(group: 1))]).strands[0].noteTable
        var body = try makeStandardScoreBody([destination])
        var arrivals = Arrivals(body: body, destination: (part: 0, strand: 0))

        arrivals.add(first, renewingNoteIDs: false, regroupingPart: 1)
        arrivals.add(second, renewingNoteIDs: false, regroupingPart: 2)
        arrivals.land(in: &body)

        #expect(body.parts[0].strands[0].noteTable.map { $0.ornamentation?.arpeggio?.group } == [1, 2, 3])
    }

    @Test
    func add_regroupingPart_keepsARollAcrossStrandsTogether() throws {
        let destination = try renderingPart([WrittenNote(0, 1, .c4, rollOrnamentation(group: 1))])
        let upper = try renderingPart([WrittenNote(1, 1, .e4, rollOrnamentation(group: 1))]).strands[0].noteTable
        let lower = try renderingPart([WrittenNote(1, 1, .g3, rollOrnamentation(group: 1)),
                                       WrittenNote(2, 1, .f3, rollOrnamentation(group: 2))]).strands[0].noteTable
        var body = try makeStandardScoreBody([destination])
        var arrivals = Arrivals(body: body, destination: (part: 0, strand: 0))

        arrivals.add(upper, renewingNoteIDs: false, regroupingPart: 1)
        arrivals.add(lower, renewingNoteIDs: false, regroupingPart: 1)
        arrivals.land(in: &body)

        let groups = Dictionary(uniqueKeysWithValues: body.parts[0].strands[0].noteTable.map { ($0.startPitch, $0.ornamentation?.arpeggio?.group) })

        #expect(groups == [.c4: 1, .e4: 2, .g3: 2, .f3: 3])
    }

    @Test
    func add_renewingNoteIDs_recordsTheCopies() throws {
        let source = try renderingPart([WrittenNote(0, 1, .c4), WrittenNote(1, 1, .d4)]).strands[0].noteTable
        var body = try makeStandardScoreBody([Part(name: "Flute")])
        var arrivals = Arrivals(body: body, destination: (part: 0, strand: 0))

        arrivals.add(source, renewingNoteIDs: true, regroupingPart: nil)
        arrivals.land(in: &body)

        let landed = body.parts[0].strands[0].noteTable

        #expect(landed.map(\.startPitch) == [.c4, .d4])
        #expect(landed.map(\.noteID) == source.map { arrivals.copies[$0.noteID] })
        #expect(Set(landed.map(\.noteID)).isDisjoint(with: source.map(\.noteID)))
    }

    @Test
    func add_slurIDsInUse_areRenamedApart() throws {
        let work = slurredViolinWork()
        let source = violinStrands(work)[0].noteTable
        var body = try #require(work.content.body as? Work.ScoreBody<Pitch>)
        var arrivals = Arrivals(body: body, destination: (part: 0, strand: 0))

        arrivals.add(source, renewingNoteIDs: true, regroupingPart: nil)
        arrivals.add(source, renewingNoteIDs: true, regroupingPart: nil)
        arrivals.land(in: &body)

        #expect(slurIDs(in: body.parts[0].strands[0]) == ["1", "2", "3"])
    }

    @Test
    func land_changesOnlyTheDestinationStrand() throws {
        let part = try renderingStrandedPart([[WrittenNote(0, 1, .c4)], [WrittenNote(0, 1, .c3)]])
        let source = try renderingPart([WrittenNote(1, 1, .g3)]).strands[0].noteTable
        var body = try makeStandardScoreBody([part])
        var arrivals = Arrivals(body: body, destination: (part: 0, strand: 1))

        arrivals.add(source, renewingNoteIDs: false, regroupingPart: nil)

        #expect(body.parts[0].strands[1].noteTable.count == 1)

        arrivals.land(in: &body)

        #expect(body.parts[0].strands[0].noteTable.map(\.startPitch) == [.c4])
        #expect(body.parts[0].strands[1].noteTable.map(\.startPitch) == [.c3, .g3])
    }
}
