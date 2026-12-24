// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct WorkKeyDetectionOptionsTests {
}

// MARK: -

extension WorkKeyDetectionOptionsTests {
    @Test
    func defaultWallSegmentLength_isTwoSeconds() {
        #expect(Work.KeyDetectionOptions.defaultWallSegmentLength == positiveSeconds(2))
    }

    @Test
    func equality() {
        let partID = PartID()
        let options = Work.KeyDetectionOptions(changes: .allowed(.usual),
                                               scope: Work.Scope(parts: [partID]))

        #expect(options == Work.KeyDetectionOptions(changes: .allowed(.usual),
                                                    scope: Work.Scope(parts: [partID])))
        #expect(options != Work.KeyDetectionOptions(changes: .allowed(.more),
                                                    scope: Work.Scope(parts: [partID])))
        #expect(options != Work.KeyDetectionOptions(changes: .allowed(.usual)))
    }

    @Test
    func hashable() {
        let set: Set = [Work.KeyDetectionOptions(),
                        Work.KeyDetectionOptions(),
                        Work.KeyDetectionOptions(changes: .allowed(.fewer))]

        #expect(set.count == 2)
    }

    @Test
    func init_defaults() {
        let options = Work.KeyDetectionOptions()

        #expect(options.changes == .none)
        #expect(options.scope == .all)
        #expect(options.wallSegmentLength == Work.KeyDetectionOptions.defaultWallSegmentLength)
    }

    @Test
    func init_values() {
        let partID = PartID()
        let options = Work.KeyDetectionOptions(changes: .allowed(.more),
                                               scope: Work.Scope(parts: [partID]))

        #expect(options.changes == .allowed(.more))
        #expect(options.scope == Work.Scope(parts: [partID]))
    }

    @Test
    func properties_areMutable() {
        var options = Work.KeyDetectionOptions()

        options.changes = .allowed(.fewer)
        options.scope = Work.Scope(parts: [PartID()])

        #expect(options.changes == .allowed(.fewer))
        #expect(options.scope != .all)
    }

    @Test
    func wallSegmentLength_isKeptAndCompared() {
        let options = Work.KeyDetectionOptions(wallSegmentLength: positiveSeconds(5))

        #expect(options.wallSegmentLength == positiveSeconds(5))
        #expect(options != Work.KeyDetectionOptions())
    }
}
