// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct RenderingOptionsTests {
}

// MARK: -

extension RenderingOptionsTests {
    @Test
    func equality() {
        let options = RenderingOptions(fermataMode: .stretchedNotes)

        #expect(options == RenderingOptions(fermataMode: .stretchedNotes))
    }

    @Test
    func inequality() {
        #expect(RenderingOptions(fermataMode: .notRealized) != RenderingOptions())
        #expect(RenderingOptions(letsHarpStringsRing: true) != RenderingOptions())
        #expect(RenderingOptions(rollsHarpChords: true) != RenderingOptions())
        #expect(RenderingOptions(soundsHarpHarmonics: true) != RenderingOptions())
    }

    @Test
    func init_defaultsToTempoChanges() {
        #expect(RenderingOptions().fermataMode == .tempoChanges)
    }

    @Test
    func init_doesNotLetHarpStringsRing() {
        #expect(!RenderingOptions().letsHarpStringsRing)
    }

    @Test
    func init_doesNotRollHarpChords() {
        #expect(!RenderingOptions().rollsHarpChords)
    }

    @Test
    func init_doesNotSoundHarpHarmonics() {
        #expect(!RenderingOptions().soundsHarpHarmonics)
    }

    @Test
    func init_storesLetsHarpStringsRing() {
        #expect(RenderingOptions(letsHarpStringsRing: true).letsHarpStringsRing)
    }

    @Test
    func init_storesRollsHarpChords() {
        #expect(RenderingOptions(rollsHarpChords: true).rollsHarpChords)
    }

    @Test
    func init_storesSoundsHarpHarmonics() {
        #expect(RenderingOptions(soundsHarpHarmonics: true).soundsHarpHarmonics)
    }

    @Test
    func init_storesTheFermataMode() {
        #expect(RenderingOptions(fermataMode: .notRealized).fermataMode == .notRealized)
    }
}
