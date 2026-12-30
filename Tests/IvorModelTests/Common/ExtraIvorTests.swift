// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct ExtraIvorTests {
}

// MARK: -

extension ExtraIvorTests {
    private typealias NoteTableSB = NoteTable<ScoreTime, Pitch>

    @Test
    func accent() {
        #expect(Extra.accent.name == "accent")
        #expect(Extra.accent.values.isEmpty)
    }

    @Test
    func accentAndSlurStart_roundTripThroughNoteTableEntry() {
        var table = NoteTableSB()

        table.insert(attack: 0,
                     duration: 1,
                     pitch: .c4,
                     extras: Extras(elements: [Extra(name: Extra.accent.name, values: []),
                                               Extra(name: Extra.slurStart.name,
                                                     values: [.string("1")])]))

        var foundAccent = false
        var foundSlurID: String?

        for note in table {
            for extra in note.extras?.elements ?? [] {
                if extra.name == Extra.accent.name {
                    foundAccent = true
                } else if extra.name == Extra.slurStart.name,
                          case let .string(value)? = extra.values.first {
                    foundSlurID = value
                }
            }
        }

        #expect(foundAccent)
        #expect(foundSlurID == "1")
    }

    @Test
    func articulation() {
        #expect(Extra.articulation.name == "articulation")
        #expect(Extra.articulation.values.isEmpty)
    }

    @Test
    func attackVelocity() {
        #expect(Extra.attackVelocity.name == "attackVelocity")
        #expect(Extra.attackVelocity.values.isEmpty)
    }

    @Test
    func attackVelocityAndExpressionValue_roundTripThroughDynamicMapEntry() {
        var dynamicMap = DynamicMap<ScoreTime>()

        dynamicMap.insert(time: 1,
                          dynamic: .mf,
                          extras: Extras(elements: [Extra(name: Extra.attackVelocity.name,
                                                          values: [.int(84)]),
                                                    Extra(name: Extra.expressionValue.name,
                                                          values: [.int(100)])]))

        var foundVelocity: Int?
        var foundExpression: Int?

        for entry in dynamicMap {
            for extra in entry.extras?.elements ?? [] {
                if extra.name == Extra.attackVelocity.name,
                   case let .int(value)? = extra.values.first {
                    foundVelocity = value
                } else if extra.name == Extra.expressionValue.name,
                          case let .int(value)? = extra.values.first {
                    foundExpression = value
                }
            }
        }

        #expect(foundVelocity == 84)
        #expect(foundExpression == 100)
    }

    @Test
    func breathMark() {
        #expect(Extra.breathMark.name == "breathMark")
        #expect(Extra.breathMark.values.isEmpty)
    }

    @Test
    func downBow() {
        #expect(Extra.downBow.name == "downBow")
        #expect(Extra.downBow.values.isEmpty)
    }

    @Test
    func dynamicMark() {
        #expect(Extra.dynamicMark.name == "dynamicMark")
        #expect(Extra.dynamicMark.values.isEmpty)
    }

    @Test
    func dynamicMark_roundTripsThroughDynamicMapEntry() {
        var dynamicMap = DynamicMap<ScoreTime>()

        dynamicMap.insert(time: 1,
                          dynamic: .mf,
                          extras: Extras(elements: [Extra(name: Extra.dynamicMark.name,
                                                          values: [.string("sfz")])]))

        var found = false

        for entry in dynamicMap {
            if let mark = entry.extras?.elements.first(where: { $0.name == Extra.dynamicMark.name }),
               case let .string(text)? = mark.values.first {
                found = true

                #expect(text == "sfz")
            }
        }

        #expect(found)
    }

    @Test
    func dynamicWords() {
        #expect(Extra.dynamicWords.name == "dynamicWords")
        #expect(Extra.dynamicWords.values.isEmpty)
    }

    @Test
    func exportBeam() {
        #expect(Extra.exportBeam.name == "exportBeam")
        #expect(Extra.exportBeam.values.isEmpty)
    }

    @Test
    func exportClef() {
        #expect(Extra.exportClef.name == "exportClef")
        #expect(Extra.exportClef.values.isEmpty)
    }

    @Test
    func exportStaff() {
        #expect(Extra.exportStaff.name == "exportStaff")
        #expect(Extra.exportStaff.values.isEmpty)
    }

    @Test
    func exportVoice() {
        #expect(Extra.exportVoice.name == "exportVoice")
        #expect(Extra.exportVoice.values.isEmpty)
    }

    @Test
    func expressionValue() {
        #expect(Extra.expressionValue.name == "expressionValue")
        #expect(Extra.expressionValue.values.isEmpty)
    }

    @Test
    func fingering() {
        #expect(Extra.fingering.name == "fingering")
        #expect(Extra.fingering.values.isEmpty)
    }

    @Test
    func harmonic() {
        #expect(Extra.harmonic.name == "harmonic")
        #expect(Extra.harmonic.values.isEmpty)
    }

    @Test
    func heldSeconds() {
        #expect(Extra.heldSeconds.name == "heldSeconds")
        #expect(Extra.heldSeconds.values.isEmpty)
    }

    @Test
    func marcato() {
        #expect(Extra.marcato.name == "marcato")
        #expect(Extra.marcato.values.isEmpty)
    }

    @Test
    func meterSymbol() {
        #expect(Extra.meterSymbol.name == "meterSymbol")
        #expect(Extra.meterSymbol.values.isEmpty)
    }

    @Test
    func meterSymbolAndMidiTimeSignature_roundTripThroughMeterTableEntry() throws {
        var meterTable = MeterTable()

        try meterTable.insert(scoreTime: 0,
                              meter: meter("4/4"),
                              extras: Extras(elements: [Extra(name: Extra.meterSymbol.name,
                                                              values: [.string("common")]),
                                                        Extra(name: Extra.midiTimeSignature.name,
                                                              values: [.int(24), .int(8)])]))

        let data = try JSONEncoder().encode(meterTable)
        let entry = try #require(try JSONDecoder().decode(MeterTable.self, from: data).first)

        #expect(extraValues(Extra.meterSymbol, in: entry.extras) == [.string("common")])
        #expect(extraValues(Extra.midiTimeSignature, in: entry.extras) == [.int(24), .int(8)])
    }

    @Test
    func midiChannel() {
        #expect(Extra.midiChannel.name == "midiChannel")
        #expect(Extra.midiChannel.values.isEmpty)
    }

    @Test
    func midiKeyPressure() {
        #expect(Extra.midiKeyPressure.name == "midiKeyPressure")
        #expect(Extra.midiKeyPressure.values.isEmpty)
    }

    @Test
    func midiPan() {
        #expect(Extra.midiPan.name == "midiPan")
        #expect(Extra.midiPan.values.isEmpty)
    }

    @Test
    func midiTimeCode() {
        #expect(Extra.midiTimeCode.name == "midiTimeCode")
        #expect(Extra.midiTimeCode.values.isEmpty)
    }

    @Test
    func midiTimeSignature() {
        #expect(Extra.midiTimeSignature.name == "midiTimeSignature")
        #expect(Extra.midiTimeSignature.values.isEmpty)
    }

    @Test
    func midiUnpitched() {
        #expect(Extra.midiUnpitched.name == "midiUnpitched")
        #expect(Extra.midiUnpitched.values.isEmpty)
    }

    @Test
    func midiUnpitched_roundTripsThroughInstrumentTableEntry() {
        var instrumentTable = InstrumentTable<ScoreTime>()

        instrumentTable.insert(time: 1,
                               instrumentID: nil,
                               extras: Extras(elements: [Extra(name: Extra.midiUnpitched.name,
                                                               values: [.int(41)])]))

        var foundNoteNumber: Int?

        for entry in instrumentTable {
            for extra in entry.extras?.elements ?? [] {
                if extra.name == Extra.midiUnpitched.name,
                   case let .int(value)? = extra.values.first {
                    foundNoteNumber = value
                }
            }
        }

        #expect(foundNoteNumber == 41)
    }

    @Test
    func nonArpeggio() {
        #expect(Extra.nonArpeggio.name == "nonArpeggio")
        #expect(Extra.nonArpeggio.values.isEmpty)
    }

    @Test
    func ornamentNote() {
        #expect(Extra.ornamentNote.name == "ornamentNote")
        #expect(Extra.ornamentNote.values.isEmpty)
    }

    @Test
    func pizzicato() {
        #expect(Extra.pizzicato.name == "pizzicato")
        #expect(Extra.pizzicato.values.isEmpty)
    }

    @Test
    func rampDuration() {
        #expect(Extra.rampDuration.name == "rampDuration")
        #expect(Extra.rampDuration.values.isEmpty)
    }

    @Test
    func rampEndTempo() {
        #expect(Extra.rampEndTempo.name == "rampEndTempo")
        #expect(Extra.rampEndTempo.values.isEmpty)
    }

    @Test
    func rampStartTempo() {
        #expect(Extra.rampStartTempo.name == "rampStartTempo")
        #expect(Extra.rampStartTempo.values.isEmpty)
    }

    @Test
    func releaseVelocity() {
        #expect(Extra.releaseVelocity.name == "releaseVelocity")
        #expect(Extra.releaseVelocity.values.isEmpty)
    }

    @Test
    func slurEnd() {
        #expect(Extra.slurEnd.name == "slurEnd")
        #expect(Extra.slurEnd.values.isEmpty)
    }

    @Test
    func slurStart() {
        #expect(Extra.slurStart.name == "slurStart")
        #expect(Extra.slurStart.values.isEmpty)
    }

    @Test
    func staccato() {
        #expect(Extra.staccato.name == "staccato")
        #expect(Extra.staccato.values.isEmpty)
    }

    @Test
    func tempoText() {
        #expect(Extra.tempoText.name == "tempoText")
        #expect(Extra.tempoText.values.isEmpty)
    }

    @Test
    func tempoText_roundTripsThroughTempoMapEntry() {
        var tempoMap = TempoMap()

        tempoMap.insert(scoreTime: 1,
                        tempo: Tempo(120),
                        extras: Extras(elements: [Extra(name: Extra.tempoText.name,
                                                        values: [.string("Allegro")])]))

        var found = false

        for entry in tempoMap {
            if let mark = entry.extras?.elements.first(where: { $0.name == Extra.tempoText.name }),
               case let .string(text)? = mark.values.first {
                found = true

                #expect(text == "Allegro")
            }
        }

        #expect(found)
    }

    @Test
    func tenuto() {
        #expect(Extra.tenuto.name == "tenuto")
        #expect(Extra.tenuto.values.isEmpty)
    }

    @Test
    func turn() {
        #expect(Extra.turn.name == "turn")
        #expect(Extra.turn.values.isEmpty)
    }

    @Test
    func upBow() {
        #expect(Extra.upBow.name == "upBow")
        #expect(Extra.upBow.values.isEmpty)
    }
}
