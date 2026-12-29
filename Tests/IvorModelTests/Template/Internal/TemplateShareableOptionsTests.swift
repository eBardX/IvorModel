// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct TemplateShareableOptionsTests {
}

// MARK: -

extension TemplateShareableOptionsTests {
    @Test
    func isShareable_aboutOnePart_isFalse() {
        let length = StandardScoreOptions.Length.duration(4)
        let options = [StandardScoreOptions(length: .noteCount(4)),
                       StandardScoreOptions(length: length, constraints: .init(allowedPitches: [.c4])),
                       StandardScoreOptions(length: length, constraints: .init(pitchRange: .c4 ... .e4)),
                       StandardScoreOptions(length: length, cadence: .init(pitches: [.c4], minimumLength: length)),
                       StandardScoreOptions(length: length, startPitch: .c4),
                       StandardScoreOptions(length: length, phrase: .init(noteEvents: [])),
                       StandardScoreOptions(length: length, templateMix: .blend([]))]

        #expect(options.map(\.isShareable) == Array(repeating: false, count: options.count))
    }

    @Test
    func isShareable_generalOptions_isTrue() {
        let options = StandardScoreOptions(order: 2,
                                           length: .duration(4),
                                           backsOff: true,
                                           contrast: 2,
                                           constraints: .init(allowsRests: false),
                                           startDuration: 1,
                                           pitchChain: .init())

        #expect(options.isShareable)
    }

    @Test
    func needsPitchChain() {
        #expect(!StandardScoreOptions().needsPitchChain)
        #expect(StandardScoreOptions(pitchChain: .init()).needsPitchChain)
    }

    @Test
    func shareableOptions_everyKind_areItsOwn() {
        let options: [Template.AnyGenerationOptions] = [.absoluteScore(.init(order: 1)),
                                                        .absoluteWall(.init(order: 2)),
                                                        .keyboardScore(.init(order: 3)),
                                                        .keyboardWall(.init(order: 4)),
                                                        .standardScore(.init(order: 5)),
                                                        .standardWall(.init(order: 6))]

        #expect(options.map(\.shareableOptions.topOrder) == [1, 2, 3, 4, 5, 6])
    }

    @Test
    func topOrder_isTheHighestOfEitherChain() {
        #expect(StandardScoreOptions(order: 2).topOrder == 2)
        #expect(StandardScoreOptions(order: 1, mixing: .blend(with: 3, weight: 0.5)).topOrder == 3)
        #expect(StandardScoreOptions(order: 1, pitchChain: .init(order: 4)).topOrder == 4)
        #expect(StandardScoreOptions(order: 3, pitchChain: .init(order: 2)).topOrder == 3)
    }
}
