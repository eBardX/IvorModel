// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// The polyphony check of `Work.playabilityIssues(context:)`. Works are at ♩ = 60, so a whole note
// is four seconds. A clarinet sounds one note at once, a violin two, a guitar six and a harp eight.
struct WorkPolyphonyIssuesTests {
}

// MARK: -

extension WorkPolyphonyIssuesTests {
    @Test
    func bowedString_breaksChordsOfUpToFour() throws {
        let pitches: [Pitch] = ["G3", "D4", "B4", "G5", "B5"]

        #expect(try violinIssueKinds(pitches.prefix(3).map { WrittenNote(0, 1, $0) }).isEmpty)
        #expect(try violinIssueKinds(pitches.prefix(4).map { WrittenNote(0, 1, $0) }).isEmpty)
        #expect(try violinIssueKinds(pitches.map { WrittenNote(0, 1, $0) }) == [.tooManyNotes(count: 5, limit: 2)])

        // Three notes held, but not struck together:
        let held = [WrittenNote(0, 2, "G3"), WrittenNote(0, 2, "D4"), WrittenNote(1, 1, "B4")]

        #expect(try violinIssueKinds(held) == [.tooManyNotes(count: 3, limit: 2)])
    }

    @Test
    func chord_overTheLimit_givesOneWarningAtItsFirstNote() throws {
        let part = try PlayabilityFixture.part([WrittenNote(1, 1, "C5"), WrittenNote(1, 1, "E5")])
        let issues = try PlayabilityFixture.issues([part])
        let issue = try #require(issues.first)

        #expect(issues.count == 1)
        #expect(issue.kind == .tooManyNotes(count: 2, limit: 1))
        #expect(issue.severity == .warning)
        #expect(issue.time == .score(scoreTime(1)))
        #expect(issue.noteID == part.strands[0].noteTable.first?.noteID)
        #expect(issue.strandID == part.strandIDs[0])
        #expect(issue.instrumentID == PlayabilityFixture.clarinet)
        #expect(issue.side == nil)
        #expect(issue.octaveShift == nil)
    }

    @Test
    func chord_withinTheLimit() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C5"), WrittenNote(0, 1, "E5")],
                                               instrumentID: PlayabilityFixture.violin)

        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    @Test
    func harp_countsOnlyNotesPluckedTogether() throws {
        let pitches: [Pitch] = ["C3", "D3", "E3", "F3", "G3", "A3", "B3", "C4", "D4"]
        let run = try PlayabilityFixture.part(pitches.enumerated().map { WrittenNote(frac($0.offset, 8), 4, $0.element) },
                                              instrumentID: PlayabilityFixture.harp)
        let chord = try PlayabilityFixture.part(pitches.map { WrittenNote(0, 1, $0) },
                                                instrumentID: PlayabilityFixture.harp)

        #expect(try PlayabilityFixture.issues([run]).isEmpty)
        #expect(try PlayabilityFixture.issues([chord]).map(\.kind) == [.tooManyNotes(count: 9, limit: 8)])
    }

    @Test
    func heldNote_countsAtLaterAttacks() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 2, "C5"), WrittenNote(1, 1, "E5"), WrittenNote(2, 1, "G5")])

        #expect(try PlayabilityFixture.issues([part]).map(\.time) == [.score(scoreTime(1))])
    }

    @Test
    func instruments_areCountedApart() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "C5")])
        var other = try PlayabilityFixture.part([WrittenNote(0, 1, "E5")]).strands[0]
        var table = InstrumentTable<ScoreTime>()

        table.insert(time: 0, instrumentID: PlayabilityFixture.trombone)
        other.instrumentTable = table
        part.strands.append(other)

        #expect(try !PlayabilityFixture.issues([part]).contains { $0.kind == .tooManyNotes(count: 2, limit: 1) })
    }

    @Test
    func ornaments_doNotCount() throws {
        let grace = try ScoreNotes.Ornamentation(graceBefore: graceFigure([.d5], isSlashed: true))
        let part = try PlayabilityFixture.part([WrittenNote(1, 1, "C5", grace)])

        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    // At ♩ = 60, 1/40 of a whole note is a tenth of a second.
    @Test(arguments: [(Number(1) + frac(1, 40), 0),
                      (Number(1) + frac(1, 39), 1)])
    func overlap_upToATenthOfASecondIsIgnored(duration: Number,
                                              issueCount: Int) throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, duration, "C5"), WrittenNote(1, 1, "E5")])

        #expect(try PlayabilityFixture.issues([part]).count == issueCount)
    }

    @Test
    func players_multiplyTheLimit() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "C5"), WrittenNote(0, 1, "E5"), WrittenNote(0, 1, "G5")])

        part.players = try #require(Players(count: 2))
        #expect(try PlayabilityFixture.issues([part]).map(\.kind) == [.tooManyNotes(count: 3, limit: 2)])

        part.players = try #require(Players(count: 3))
        #expect(try PlayabilityFixture.issues([part]).isEmpty)

        part.players = .section
        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    @Test
    func roll_countsAsNoMoreThanTheLimit() throws {
        let pitches: [Pitch] = ["G3", "D4", "B4", "G5"]
        let rolled = pitches.map { WrittenNote(0, 1, $0, rollMark()) }
        let alone = try PlayabilityFixture.part(rolled,
                                                instrumentID: PlayabilityFixture.violin)
        let withAnother = try PlayabilityFixture.part(rolled + [WrittenNote(0, 1, "D6")],
                                                      instrumentID: PlayabilityFixture.violin)

        #expect(try PlayabilityFixture.issues([alone]).isEmpty)
        #expect(try PlayabilityFixture.issues([withAnother]).map(\.kind) == [.tooManyNotes(count: 3, limit: 2)])
    }

    @Test
    func strands_areCountedTogether() throws {
        var part = try PlayabilityFixture.part([WrittenNote(0, 1, "C5")])

        try part.strands.append(PlayabilityFixture.part([WrittenNote(0, 1, "E5")]).strands[0])

        #expect(try PlayabilityFixture.issues([part]).map(\.kind) == [.tooManyNotes(count: 2, limit: 1)])
    }

    @Test
    func unisons_countOnce() throws {
        let part = try PlayabilityFixture.part([WrittenNote(0, 1, "C5"), WrittenNote(0, 1, "C5")])

        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    @Test
    func unlimitedInstrument_isNotChecked() throws {
        let pitches: [Pitch] = ["C3", "D3", "E3", "F3", "G3", "A3", "B3", "C4", "D4", "E4", "F4", "G4"]
        let part = try PlayabilityFixture.part(pitches.map { WrittenNote(0, 1, $0) },
                                               instrumentID: PlayabilityFixture.vanilla)

        #expect(try PlayabilityFixture.issues([part]).isEmpty)
    }

    @Test
    func wallTimes_areChecked() throws {
        var part = Part<WallTime, Pitch>(name: "Clarinet")

        part.strands[0].noteTable.insert(attack: 0, duration: WallDuration(numberValue: 2).require(), pitch: "C5")
        part.strands[0].noteTable.insert(attack: WallTime(numberValue: 1).require(), duration: 1, pitch: "E5")

        let work = PlayabilityFixture.work(.standardWall([part], KeyTable()))

        #expect(try work.playabilityIssues().map(\.time) == [.wall(WallTime(numberValue: 1).require())])
    }
}
