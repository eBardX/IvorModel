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
                                                      .pedalNotOnInstrument(.soft),
                                                      .tooLittleChangeTime(available: wallDuration(1_000), needed: positiveSeconds(5)),
                                                      .tooManyNotes(count: 3, limit: 2)]

        #expect(kinds.count == 8)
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
        #expect(Work.PlayabilityIssue.Kind.tooLittleChangeTime(available: wallDuration(1_000), needed: positiveSeconds(5)).severity == .warning)
        #expect(Work.PlayabilityIssue.Kind.tooManyNotes(count: 3, limit: 2).severity == .warning)
    }
}
