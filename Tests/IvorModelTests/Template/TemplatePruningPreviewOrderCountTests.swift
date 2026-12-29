// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct TemplatePruningPreviewOrderCountTests {
}

// MARK: -

extension TemplatePruningPreviewOrderCountTests {
    @Test
    func equality() {
        let count = Template.PruningPreview.OrderCount(keptCount: 3, order: 1, prunedCount: 2)

        #expect(count == Template.PruningPreview.OrderCount(keptCount: 3, order: 1, prunedCount: 2))
        #expect(count != Template.PruningPreview.OrderCount(keptCount: 2, order: 1, prunedCount: 3))
        #expect(count != Template.PruningPreview.OrderCount(keptCount: 3, order: 2, prunedCount: 2))
    }
}
