// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkHarpPedalIssueTests {
}

// MARK: -

extension WorkHarpPedalIssueTests {
    @Test
    func equality() {
        let time = WorkTime.score(scoreTime(1))

        let issue = Work.HarpPedalIssue(kind: .tooManyPedals, time: time)

        #expect(issue == Work.HarpPedalIssue(kind: .tooManyPedals, time: time))
    }

    @Test
    func hashable() {
        let time = WorkTime.score(scoreTime(1))
        let issues: Set = [Work.HarpPedalIssue(kind: .tooManyPedals, time: time),
                           Work.HarpPedalIssue(kind: .tooManyPedals, time: time),
                           Work.HarpPedalIssue(kind: .changeTooSoon, time: time)]

        #expect(issues.count == 2)
    }

    @Test
    func inequality() {
        let issue = Work.HarpPedalIssue(kind: .uncoveredNote, time: .score(scoreTime(1)))

        #expect(issue != Work.HarpPedalIssue(kind: .uncoveredNote, time: .score(scoreTime(2))))
        #expect(issue != Work.HarpPedalIssue(kind: .uncoveredNote, time: .score(scoreTime(1)), noteID: NoteID()))
    }

    @Test
    func init_defaults() {
        let issue = Work.HarpPedalIssue(kind: .changeTooSoon, time: .score(scoreTime(2)))

        #expect(issue.entryID == nil)
        #expect(issue.fix == nil)
        #expect(issue.fixTime == nil)
        #expect(issue.kind == .changeTooSoon)
        #expect(issue.noteID == nil)
        #expect(issue.strandID == nil)
        #expect(issue.time == .score(scoreTime(2)))
    }

    @Test
    func init_severityFollowsKind() {
        let time = WorkTime.wall(wallTime(500))

        #expect(Work.HarpPedalIssue(kind: .uncoveredNote, time: time).severity == .error)
        #expect(Work.HarpPedalIssue(kind: .wireStringRinging, time: time).severity == .warning)
    }

    @Test
    func init_storesValues() {
        let entryID = EntryID()
        let fix = HarpPedals.Changes([.f: .sharp])
        let noteID = NoteID()
        let strandID = StrandID()
        let issue = Work.HarpPedalIssue(kind: .uncoveredNote,
                                        time: .score(scoreTime(3)),
                                        entryID: entryID,
                                        noteID: noteID,
                                        strandID: strandID,
                                        fix: fix,
                                        fixTime: .score(scoreTime(2)))

        #expect(issue.entryID == entryID)
        #expect(issue.fix == fix)
        #expect(issue.fixTime == .score(scoreTime(2)))
        #expect(issue.noteID == noteID)
        #expect(issue.strandID == strandID)
        #expect(issue.time == .score(scoreTime(3)))
    }
}
