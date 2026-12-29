// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct TemplatePruningPreviewTests {
}

// MARK: -

extension TemplatePruningPreviewTests {
    @Test
    func counts_addUpTheOrders() {
        let preview = Template.PruningPreview(orderCounts: [.init(keptCount: 3, order: 0, prunedCount: 0),
                                                            .init(keptCount: 2, order: 1, prunedCount: 4)])

        #expect(preview.keptCount == 5)
        #expect(preview.prunedCount == 4)
    }
}
