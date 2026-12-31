// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct RendererGracePlanTests {
}

// MARK: -

extension RendererGracePlanTests {
    @Test
    func amounts_usesUpTheFirstSideFirst() {
        let plan = Renderer<ScoreTime, Pitch>.GracePlan(inside: frac(1, 32),
                                                        lengths: [frac(1, 64), frac(1, 64), frac(1, 64)],
                                                        outside: frac(1, 64))
        let before = plan.amounts(isBefore: true)
        let after = plan.amounts(isBefore: false)

        #expect(before.map(\.outside) == [frac(1, 64), 0, 0])
        #expect(before.map(\.inside) == [0, frac(1, 64), frac(1, 64)])
        #expect(after.map(\.outside) == [0, 0, frac(1, 64)])
        #expect(after.map(\.inside) == [frac(1, 64), frac(1, 64), 0])
    }

    @Test
    func init_storesEveryField() {
        let plan = Renderer<ScoreTime, Pitch>.GracePlan(inside: frac(1, 64),
                                                        lengths: [frac(1, 64), frac(1, 64)],
                                                        outside: frac(1, 64))

        #expect(plan.inside == frac(1, 64))
        #expect(plan.lengths == [frac(1, 64), frac(1, 64)])
        #expect(plan.outside == frac(1, 64))
    }
}
