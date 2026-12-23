// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct HarpPedalTableErrorTests {
}

// MARK: -

extension HarpPedalTableErrorTests {
    private typealias ErrorSB = HarpPedalTable<ScoreTime>.Error

    @Test
    func category() {
        #expect(ErrorSB.invalidAugmentationFactor(2).category != nil)
    }

    @Test
    func message_augmentFailure() {
        #expect(ErrorSB.augmentFailure(0).message.contains("augment"))
    }

    @Test
    func message_diminishFailure() {
        #expect(ErrorSB.diminishFailure(0).message.contains("diminish"))
    }

    @Test
    func message_entryExists() {
        #expect(ErrorSB.entryExists(4).message.contains("already exists"))
    }

    @Test
    func message_invalidAnchor() {
        #expect(ErrorSB.invalidAnchor.message.contains("anchor"))
    }

    @Test
    func message_invalidAugmentationFactor() {
        #expect(ErrorSB.invalidAugmentationFactor(0).message.contains("augmentation factor"))
    }

    @Test
    func message_invalidDiminutionFactor() {
        #expect(ErrorSB.invalidDiminutionFactor(0).message.contains("diminution factor"))
    }

    @Test
    func message_moveFailure() {
        #expect(ErrorSB.moveFailure(0).message.contains("move"))
    }

    @Test
    func message_reverseFailure() {
        #expect(ErrorSB.reverseFailure(0).message.contains("reverse"))
    }
}
