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
        #expect(KeyTable<ScoreTime>.Error.entryExists(0).category != nil)
    }

    @Test
    func equality() {
        #expect(KeyTable<ScoreTime>.Error.entryExists(1) == .entryExists(1))
        #expect(KeyTable<ScoreTime>.Error.entryExists(1) != .entryExists(2))
        #expect(KeyTable<ScoreTime>.Error.invalidAugmentationFactor(0) != .invalidDiminutionFactor(0))
    }

    @Test
    func messages() {
        #expect(KeyTable<ScoreTime>.Error.augmentFailure(2).message.contains("augment"))
        #expect(KeyTable<ScoreTime>.Error.diminishFailure(2).message.contains("diminish"))
        #expect(KeyTable<ScoreTime>.Error.entryExists(2).message.contains("already exists"))
        #expect(KeyTable<ScoreTime>.Error.invalidAugmentationFactor(frac(1, 2)).message.contains("augmentation"))
        #expect(KeyTable<ScoreTime>.Error.invalidDiminutionFactor(0).message.contains("diminution"))
    }
}
