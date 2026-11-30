// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkHarpPedalIssueSeverityTests {
}

// MARK: -

extension WorkHarpPedalIssueSeverityTests {
    @Test
    func allCasesAreDistinct() {
        let severities: Set<Work.HarpPedalIssue.Severity> = [.error, .warning]

        #expect(severities.count == 2)
    }

    @Test
    func equality() {
        #expect(Work.HarpPedalIssue.Severity.error == .error)
    }

    @Test
    func inequality() {
        #expect(Work.HarpPedalIssue.Severity.error != .warning)
    }
}
