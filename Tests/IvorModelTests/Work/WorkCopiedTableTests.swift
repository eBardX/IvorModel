// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkCopiedTableTests {
}

// MARK: -

extension WorkCopiedTableTests {
    @Test
    func allCases() {
        #expect(Work.CopiedTable.allCases == [.key, .meter, .tempo])
    }

    @Test
    func hashable() {
        let tables: Set<Work.CopiedTable> = [.key, .meter, .key]

        #expect(tables == [.key, .meter])
    }
}
