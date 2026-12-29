// © 2025–2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkErrorTests {
}

// MARK: -

extension WorkErrorTests {
    @Test
    func category() {
        #expect(Work.Error.unsupportedVersion(1).category != nil)
    }

    @Test
    func message_defaultInstrumentNotRemovable() {
        let instrumentID = InstrumentID()

        #expect(Work.Error.defaultInstrumentNotRemovable(instrumentID).message.contains(instrumentID.stringValue))
    }

    @Test
    func message_duplicateNoteID() {
        let noteID = NoteID()

        #expect(Work.Error.duplicateNoteID(noteID).message.contains(noteID.stringValue))
    }

    @Test
    func message_duplicatePartID() {
        #expect(!Work.Error.duplicatePartID(PartID()).message.isEmpty)
    }

    @Test
    func message_duplicateRealizationID() {
        #expect(!Work.Error.duplicateRealizationID(RealizationID()).message.isEmpty)
    }

    @Test
    func message_dynamicMapTransformFailure() {
        let partID = PartID()
        let msg = Work.Error.dynamicMapTransformFailure(kind: .augment,
                                                        partID: partID,
                                                        detail: "boom").message

        #expect(msg.contains("Dynamic map"))
        #expect(msg.contains(partID.stringValue))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_emptyQuantizationFactors() {
        #expect(Work.Error.emptyQuantizationFactors.message == "Invalid quantization factors: empty")
    }

    @Test
    func message_harpMuffleTableTransformFailure() {
        let partID = PartID()
        let msg = Work.Error.harpMuffleTableTransformFailure(kind: .augment,
                                                             partID: partID,
                                                             detail: "boom").message

        #expect(msg.contains("Harp muffle table"))
        #expect(msg.contains(partID.stringValue))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_harpPedalTableTransformFailure() {
        let msg = Work.Error.harpPedalTableTransformFailure(kind: .augment,
                                                            partID: PartID(),
                                                            detail: "boom").message

        #expect(msg.contains("Harp pedal table"))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_instrumentInUse() {
        let instrumentID = InstrumentID()

        #expect(Work.Error.instrumentInUse(instrumentID).message.contains(instrumentID.stringValue))
    }

    @Test
    func message_instrumentTableTransformFailure() {
        let partID = PartID()
        let msg = Work.Error.instrumentTableTransformFailure(kind: .augment,
                                                             partID: partID,
                                                             detail: "boom").message

        #expect(msg.contains("Instrument table"))
        #expect(msg.contains(partID.stringValue))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_invalidKeyboardLayout() {
        let msg = Work.Error.invalidKeyboardLayout(.slotOutsidePeriod(index: 2)).message

        #expect(msg == TuningError.invalidKeyboardLayout(.slotOutsidePeriod(index: 2)).message)
        #expect(msg.contains("2"))
    }

    @Test
    func message_invalidQuantizationFactor() {
        #expect(Work.Error.invalidQuantizationFactor(-3).message == "Invalid quantization factor: -3")
    }

    @Test
    func message_keyTableTransformFailure() {
        let msg = Work.Error.keyTableTransformFailure(kind: .augment, detail: "boom").message

        #expect(msg.contains("Key table"))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_markTableTransformFailure() {
        let partID = PartID()
        let msg = Work.Error.markTableTransformFailure(kind: .augment,
                                                       partID: partID,
                                                       detail: "boom").message

        #expect(msg.contains("Mark table"))
        #expect(msg.contains(partID.stringValue))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_meterTableTransformFailure() {
        let msg = Work.Error.meterTableTransformFailure(kind: .augment,
                                                        detail: "boom").message

        #expect(msg.contains("Meter table"))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_missingKeyboardLayout() {
        #expect(!Work.Error.missingKeyboardLayout.message.isEmpty)
    }

    @Test
    func message_missingPitchStandard() {
        #expect(Work.Error.missingPitchStandard.message == "A pitch standard is required for this conversion.")
    }

    @Test
    func message_missingTuningSystem() {
        #expect(Work.Error.missingTuningSystem.message == "A tuning system is required for this conversion.")
    }

    @Test
    func message_noRealizations() {
        #expect(!Work.Error.noRealizations.message.isEmpty)
    }

    @Test
    func message_panMapTransformFailure() {
        let partID = PartID()
        let msg = Work.Error.panMapTransformFailure(kind: .augment,
                                                    partID: partID,
                                                    detail: "boom").message

        #expect(msg.contains("Pan map"))
        #expect(msg.contains(partID.stringValue))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_pedalTableTransformFailure() {
        let msg = Work.Error.pedalTableTransformFailure(kind: .augment,
                                                        partID: PartID(),
                                                        pedal: .sustain,
                                                        detail: "boom").message

        #expect(msg.contains("Pedal table"))
        #expect(msg.contains("sustain"))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_pitchNotationMismatch() {
        let msg = Work.Error.pitchNotationMismatch(expected: .standard).message

        #expect(msg.contains("standard"))
        #expect(msg.contains("pitch notation"))
    }

    @Test
    func message_strandErrors() {
        let strandID = StrandID()
        let partID = PartID()

        #expect(Work.Error.duplicateStrandID(strandID).message.contains(strandID.stringValue))
        #expect(Work.Error.partHasNoStrands(partID).message.contains(partID.stringValue))
        #expect(Work.Error.strandNotGenerated(strandID).message.contains(strandID.stringValue))
    }

    @Test
    func message_tempoMapTransformFailure() {
        let msg = Work.Error.tempoMapTransformFailure(kind: .augment,
                                                      detail: "boom").message

        #expect(msg.contains("Tempo map"))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_timeBasisMismatch() {
        let msg = Work.Error.timeBasisMismatch(expected: .wall).message

        #expect(msg.contains("wall"))
        #expect(msg.contains("time basis"))
    }

    @Test
    func message_transformFailure() {
        let partID = PartID()
        let msg = Work.Error.transformFailure(kind: .augment,
                                              partID: partID,
                                              detail: "boom").message

        #expect(msg.contains("Note table"))
        #expect(msg.contains(partID.stringValue))
        #expect(msg.contains("boom"))
    }

    @Test
    func message_unconvertiblePitch() {
        let partID = PartID()
        let msg = Work.Error.unconvertiblePitch(partID: partID).message

        #expect(msg.contains(partID.stringValue))
    }

    @Test
    func message_unknownIDs() {
        let instrumentID = InstrumentID()
        let noteID = NoteID()
        let partID = PartID()
        let strandID = StrandID()

        #expect(Work.Error.unknownInstrumentID(instrumentID).message == "No instrument in the work has ID \(instrumentID.stringValue).")
        #expect(Work.Error.unknownNoteID(noteID).message == "No note in the work has ID \(noteID.stringValue).")
        #expect(Work.Error.unknownPartID(partID).message == "No part in the work has ID \(partID.stringValue).")
        #expect(Work.Error.unknownStrandID(strandID).message == "No strand in the work has ID \(strandID.stringValue).")
    }

    @Test
    func message_unsupportedPitchConversion() {
        let msg = Work.Error.unsupportedPitchConversion(from: .keyboard,
                                                        to: .standard).message

        #expect(msg.contains("keyboard"))
        #expect(msg.contains("standard"))
    }

    @Test
    func message_unsupportedStandardConversion() {
        #expect(Work.Error.unsupportedStandardConversion.message
            == "The tuning system does not support standard pitch notation.")
    }

    @Test
    func message_unsupportedVersion() {
        let msg = Work.Error.unsupportedVersion(42).message

        #expect(msg.contains("42"))
    }

    @Test
    func message_workIsLocked() {
        #expect(!Work.Error.workIsLocked.message.isEmpty)
    }
}
