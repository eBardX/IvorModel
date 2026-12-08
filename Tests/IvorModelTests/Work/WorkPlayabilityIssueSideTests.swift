// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkPlayabilityIssueSideTests {
}

// MARK: -

extension WorkPlayabilityIssueSideTests {
    @Test
    func hashable_distinctCases() {
        let sides: Set<Work.PlayabilityIssue.Side> = [.above, .below, .above]

        #expect(sides.count == 2)
        #expect(Work.PlayabilityIssue.Side.above != .below)
    }
}
