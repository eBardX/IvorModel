// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkPartSelectionTests {
}

// MARK: -

extension WorkPartSelectionTests {
    @Test
    func equality() {
        let strandID = StrandID()

        #expect(Work.PartSelection.whole == .whole)
        #expect(Work.PartSelection.strands([strandID: .whole]) == .strands([strandID: .whole]))
        #expect(Work.PartSelection.strands([strandID: .whole]) != .strands([strandID: .notes([])]))
        #expect(Work.PartSelection.strands([strandID: .whole]) != .whole)
    }
}
