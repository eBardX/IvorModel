// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct KeyTableErrorTests {
}

// MARK: -

extension KeyTableErrorTests {
    @Test
    func category() {
        #expect(KeyTable<BeatTime>.Error.entryExists(0).category != nil)
    }

    @Test
    func equality() {
        #expect(KeyTable<BeatTime>.Error.entryExists(1) == .entryExists(1))
        #expect(KeyTable<BeatTime>.Error.entryExists(1) != .entryExists(2))
        #expect(KeyTable<BeatTime>.Error.invalidAugmentationFactor(0) != .invalidDiminutionFactor(0))
    }

    @Test
    func messages() {
        #expect(KeyTable<BeatTime>.Error.augmentFailure(2).message.contains("augment"))
        #expect(KeyTable<BeatTime>.Error.diminishFailure(2).message.contains("diminish"))
        #expect(KeyTable<BeatTime>.Error.entryExists(2).message.contains("already exists"))
        #expect(KeyTable<BeatTime>.Error.invalidAugmentationFactor(frac(1, 2)).message.contains("augmentation"))
        #expect(KeyTable<BeatTime>.Error.invalidDiminutionFactor(0).message.contains("diminution"))
    }
}
