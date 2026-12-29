// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkStrandDestinationTests {
}

// MARK: -

extension WorkStrandDestinationTests {
    @Test
    func hashable() {
        let partID = PartID()
        let destinations: Set<Work.StrandDestination> = [.newPart(name: "A"),
                                                         .newPart(name: "A"),
                                                         .newPart(name: "B"),
                                                         .newStrand(name: "A", partID: partID),
                                                         .newStrand(name: "A", partID: partID),
                                                         .newStrand(name: "A", partID: PartID())]

        #expect(destinations.count == 4)
    }
}
