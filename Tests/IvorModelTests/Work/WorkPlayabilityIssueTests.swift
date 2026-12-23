// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct WorkPlayabilityIssueTests {
}

// MARK: -

extension WorkPlayabilityIssueTests {
    @Test
    func hashable() {
        let partID = PartID()
        let first = Work.PlayabilityIssue(kind: .outsidePossibleRange,
                                          partID: partID,
                                          time: .score(scoreTime(1)),
                                          side: .above)
        let same = Work.PlayabilityIssue(kind: .outsidePossibleRange,
                                         partID: partID,
                                         time: .score(scoreTime(1)),
                                         side: .above)
        let other = Work.PlayabilityIssue(kind: .outsidePossibleRange,
                                          partID: partID,
                                          time: .score(scoreTime(1)),
                                          side: .below)

        #expect(first == same)
        #expect(first != other)
        #expect(Set([first, same, other]).count == 2)
    }

    @Test
    func init_noteFieldsDefaultToNil() {
        let partID = PartID()
        let issue = Work.PlayabilityIssue(kind: .harpDataWithoutPedalHarp,
                                          partID: partID,
                                          time: .wall(wallTime(500)))

        #expect(issue.partID == partID)
        #expect(issue.time == .wall(wallTime(500)))
        #expect(issue.instrumentID == nil)
        #expect(issue.noteID == nil)
        #expect(issue.side == nil)
        #expect(issue.strandID == nil)
    }

    @Test
    func init_storesEveryField() {
        let instrumentID = InstrumentID()
        let noteID = NoteID()
        let partID = PartID()
        let strandID = StrandID()
        let issue = Work.PlayabilityIssue(kind: .outsideTargetRange(.amateur),
                                          partID: partID,
                                          time: .score(scoreTime(2)),
                                          strandID: strandID,
                                          noteID: noteID,
                                          instrumentID: instrumentID,
                                          side: .below)

        #expect(issue.instrumentID == instrumentID)
        #expect(issue.kind == .outsideTargetRange(.amateur))
        #expect(issue.noteID == noteID)
        #expect(issue.partID == partID)
        #expect(issue.side == .below)
        #expect(issue.strandID == strandID)
        #expect(issue.time == .score(scoreTime(2)))
    }

    @Test
    func severity_followsKind() {
        let partID = PartID()
        let time = WorkTime.score(scoreTime(0))

        #expect(Work.PlayabilityIssue(kind: .harpDataWithoutPedalHarp, partID: partID, time: time).severity == .notice)
        #expect(Work.PlayabilityIssue(kind: .outsidePossibleRange, partID: partID, time: time).severity == .error)
        #expect(Work.PlayabilityIssue(kind: .outsideTargetRange(.professional), partID: partID, time: time).severity == .warning)
    }
}
