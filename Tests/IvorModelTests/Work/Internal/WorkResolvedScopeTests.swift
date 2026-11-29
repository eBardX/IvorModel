// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkResolvedScopeTests {
}

// MARK: -

extension WorkResolvedScopeTests {
    @Test
    func coversWork_everyPartWhole() {
        let partIDs = [PartID(), PartID()]
        let resolved = Work.ResolvedScope(selections: [partIDs[0]: .whole, partIDs[1]: .whole],
                                          partIDs: partIDs)

        #expect(resolved.coversWork)
    }

    @Test
    func coversWork_noParts() {
        #expect(Work.ResolvedScope(selections: [:], partIDs: []).coversWork)
    }

    @Test
    func coversWork_somePartMissingOrNotWhole() {
        let partIDs = [PartID(), PartID()]
        let missing = Work.ResolvedScope(selections: [partIDs[0]: .whole],
                                         partIDs: partIDs)
        let someStrands = Work.ResolvedScope(selections: [partIDs[0]: .whole, partIDs[1]: .strands([StrandID(): .whole])],
                                             partIDs: partIDs)

        #expect(!missing.coversWork)
        #expect(!someStrands.coversWork)
    }

    @Test
    func init_keepsTheSelections() {
        let partID = PartID()
        let resolved = Work.ResolvedScope(selections: [partID: .whole],
                                          partIDs: [partID])

        #expect(resolved.selections == [partID: .whole])
    }

    @Test
    func workTargets_coveringWork_takesWhatApplyToNames() {
        let partID = PartID()
        let resolved = Work.ResolvedScope(selections: [partID: .whole],
                                          partIDs: [partID])

        #expect(resolved.workTargets(applyTo: .all, alsoCarry: []) == [.key, .meter, .tempo])
        #expect(resolved.workTargets(applyTo: [.tempo, .dynamic], alsoCarry: []) == [.tempo])
    }

    @Test
    func workTargets_notCoveringWork_takesOnlyWhatAlsoCarryOptsIn() {
        let partIDs = [PartID(), PartID()]
        let resolved = Work.ResolvedScope(selections: [partIDs[0]: .whole],
                                          partIDs: partIDs)

        #expect(resolved.workTargets(applyTo: .all, alsoCarry: []).isEmpty)
        #expect(resolved.workTargets(applyTo: .all, alsoCarry: [.meter, .pan]) == [.meter])
        #expect(resolved.workTargets(applyTo: [.tempo], alsoCarry: [.meter]).isEmpty)
    }
}
