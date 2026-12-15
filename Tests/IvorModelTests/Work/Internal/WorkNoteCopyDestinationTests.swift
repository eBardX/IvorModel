// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkNoteCopyDestinationTests {
}

// MARK: -

extension WorkNoteCopyDestinationTests {
    @Test
    func newStrands_keepsItsPartAndChoice() {
        let partID = PartID()
        let destination = Work.NoteCopyDestination.newStrands(partID: partID,
                                                              keepsInstrumentAndDynamics: true)

        guard case let .newStrands(foundID, keepsInstrumentAndDynamics) = destination
        else { Issue.record("Expected new strands"); return }

        #expect(foundID == partID)
        #expect(keepsInstrumentAndDynamics)
    }
}
