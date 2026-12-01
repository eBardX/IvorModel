// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing
import XestiTools

struct ExtraTargetTests {
}

// MARK: -

extension ExtraTargetTests {
    @Test
    func allCases() {
        #expect(Extra.Target.allCases == [.dynamicEntry,
                                          .harpMuffleEntry,
                                          .harpPedalEntry,
                                          .instrumentEntry,
                                          .keyEntry,
                                          .markEntry,
                                          .meterEntry,
                                          .note,
                                          .panEntry,
                                          .part,
                                          .pedalEntry,
                                          .strand,
                                          .tempoEntry,
                                          .work])
    }

    @Test
    func allCases_eachTargetedByADefinitionExceptUndefinedEntries() {
        let targeted = Set(Extra.definitions.flatMap(\.targets))

        #expect(targeted == Set(Extra.Target.allCases).subtracting([.harpMuffleEntry,
                                                                    .harpPedalEntry,
                                                                    .keyEntry,
                                                                    .markEntry,
                                                                    .pedalEntry]))
    }

    @Test
    func hashable() {
        #expect(Set(Extra.Target.allCases).count == Extra.Target.allCases.count)
    }
}
