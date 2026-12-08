// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import Testing

struct WorkPlayabilityIssueSeverityTests {
}

// MARK: -

extension WorkPlayabilityIssueSeverityTests {
    @Test
    func comparable_bySeriousness() {
        #expect(Work.PlayabilityIssue.Severity.notice < .warning)
        #expect(Work.PlayabilityIssue.Severity.warning < .error)
        #expect([Work.PlayabilityIssue.Severity.error, .notice, .warning].sorted() == [.notice, .warning, .error])
    }
}
