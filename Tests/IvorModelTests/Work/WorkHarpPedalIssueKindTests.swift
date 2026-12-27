// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkHarpPedalIssueKindTests {
}

// MARK: -

extension WorkHarpPedalIssueKindTests {
    @Test
    func allCasesAreDistinct() {
        let kinds: Set<Work.HarpPedalIssue.Kind> = [.adjacentPedalsOnOneFoot,
                                                    .changeTooSoon,
                                                    .gutStringRinging,
                                                    .nonAdjacentPedalsOnOneFoot,
                                                    .tooManyPedals,
                                                    .uncoveredNote,
                                                    .wireStringRinging]

        #expect(kinds.count == 7)
    }

    @Test
    func equality() {
        #expect(Work.HarpPedalIssue.Kind.changeTooSoon == .changeTooSoon)
    }

    @Test
    func inequality() {
        #expect(Work.HarpPedalIssue.Kind.adjacentPedalsOnOneFoot != .nonAdjacentPedalsOnOneFoot)
    }

    @Test
    func severity_errors() {
        #expect(Work.HarpPedalIssue.Kind.nonAdjacentPedalsOnOneFoot.severity == .error)
        #expect(Work.HarpPedalIssue.Kind.tooManyPedals.severity == .error)
        #expect(Work.HarpPedalIssue.Kind.uncoveredNote.severity == .error)
        #expect(Work.HarpPedalIssue.Kind.unplayableMuffle.severity == .error)
    }

    @Test
    func severity_warnings() {
        #expect(Work.HarpPedalIssue.Kind.adjacentPedalsOnOneFoot.severity == .warning)
        #expect(Work.HarpPedalIssue.Kind.changeTooSoon.severity == .warning)
        #expect(Work.HarpPedalIssue.Kind.gutStringRinging.severity == .warning)
        #expect(Work.HarpPedalIssue.Kind.wireStringRinging.severity == .warning)
    }
}
