// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import Testing

struct WorkPlayabilityIssueKindTests {
}

// MARK: -

extension WorkPlayabilityIssueKindTests {
    @Test
    func hashable_distinctCases() {
        let kinds: Set<Work.PlayabilityIssue.Kind> = [.harpDataWithoutPedalHarp,
                                                      .outsidePossibleRange,
                                                      .outsideTargetRange(.amateur),
                                                      .outsideTargetRange(.professional),
                                                      .pedalNotOnInstrument(.sustain),
                                                      .pedalNotOnInstrument(.soft)]

        #expect(kinds.count == 6)
    }

    @Test
    func hashable_sameTargetGradeIsEqual() {
        #expect(Work.PlayabilityIssue.Kind.outsideTargetRange(.amateur) == .outsideTargetRange(.amateur))
        #expect(Work.PlayabilityIssue.Kind.outsideTargetRange(.amateur) != .outsideTargetRange(.professional))
    }

    @Test
    func severity() {
        #expect(Work.PlayabilityIssue.Kind.harpDataWithoutPedalHarp.severity == .notice)
        #expect(Work.PlayabilityIssue.Kind.outsidePossibleRange.severity == .error)
        #expect(Work.PlayabilityIssue.Kind.outsideTargetRange(.amateur).severity == .warning)
        #expect(Work.PlayabilityIssue.Kind.outsideTargetRange(.professional).severity == .warning)
        #expect(Work.PlayabilityIssue.Kind.pedalNotOnInstrument(.sustain).severity == .notice)
    }
}
