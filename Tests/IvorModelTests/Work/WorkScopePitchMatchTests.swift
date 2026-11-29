// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkScopePitchMatchTests {
}

// MARK: -

extension WorkScopePitchMatchTests {
    @Test
    func equality() {
        #expect(Work.Scope.PitchMatch.end == .end)
        #expect(Work.Scope.PitchMatch.end != .start)
    }

    @Test
    func hashable_casesAreDistinct() {
        let matches: Set<Work.Scope.PitchMatch> = [.either, .end, .start, .end]

        #expect(matches.count == 3)
    }
}
