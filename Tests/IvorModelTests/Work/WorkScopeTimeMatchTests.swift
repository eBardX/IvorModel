// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkScopeTimeMatchTests {
}

// MARK: -

extension WorkScopeTimeMatchTests {
    @Test
    func equality() {
        #expect(Work.Scope.TimeMatch.attack == .attack)
        #expect(Work.Scope.TimeMatch.attack != .sounding)
        #expect(Work.Scope.TimeMatch.contained != .attack)
    }

    @Test
    func hashable_casesAreDistinct() {
        let matches: Set<Work.Scope.TimeMatch> = [.attack, .contained, .sounding, .attack]

        #expect(matches.count == 3)
    }
}
