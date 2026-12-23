// © 2025–2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct PartErrorTests {
}

// MARK: -

extension PartErrorTests {
    private typealias PartSB = Part<ScoreTime, Pitch>

    @Test
    func category() {
        #expect(PartSB.Error.noteTableFailure(.invalidAnchor).category != nil)
    }

    @Test
    func message_dynamicMapFailure() {
        let msg = PartSB.Error.dynamicMapFailure(.invalidAnchor).message

        #expect(msg.contains("Dynamic map"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_harpMuffleTableFailure() {
        let msg = PartSB.Error.harpMuffleTableFailure(.invalidAnchor).message

        #expect(msg.contains("Harp muffle table"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_harpPedalTableFailure() {
        let msg = PartSB.Error.harpPedalTableFailure(.invalidAnchor).message

        #expect(msg.contains("Harp pedal table"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_instrumentTableFailure() {
        let msg = PartSB.Error.instrumentTableFailure(.invalidAnchor).message

        #expect(msg.contains("Instrument table"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_markTableFailure() {
        let msg = PartSB.Error.markTableFailure(.invalidAnchor).message

        #expect(msg.contains("Mark table"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_noteTableFailure() {
        let msg = PartSB.Error.noteTableFailure(.invalidAnchor).message

        #expect(msg.contains("Note table"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_panMapFailure() {
        let msg = PartSB.Error.panMapFailure(.invalidAnchor).message

        #expect(msg.contains("Pan map"))
        #expect(msg.contains("anchor"))
    }

    @Test
    func message_pedalTableFailure() {
        let msg = PartSB.Error.pedalTableFailure(.sostenuto, .invalidAnchor).message

        #expect(msg.contains("Pedal table"))
        #expect(msg.contains("sostenuto"))
        #expect(msg.contains("anchor"))
    }
}
