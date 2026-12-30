// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing
import XestiTools

struct ExtraDefinitionsTests {
}

// MARK: -

extension ExtraDefinitionsTests {
    @Test
    func definition_named() throws {
        let definition = try #require(Extra.definition(named: Extra.midiChannel.name))

        #expect(definition.name == Extra.midiChannel.name)
        #expect(definition.targets == [.part])
        #expect(Extra.definition(named: "unknownExtra") == nil)
        #expect(Extra.definition(named: "MidiChannel") == nil)
    }

    @Test
    func definitions_areSortedUniqueAndNormalized() {
        let names = Extra.definitions.map(\.name)

        #expect(names == names.sorted())
        #expect(Set(names).count == names.count)
        #expect(names.allSatisfy { Extra.Name.normalized($0) == $0 })
        #expect(names.allSatisfy { $0.stringValue.first?.isLowercase == true })
    }

    @Test
    func definitions_coverEveryIvorExtra() {
        let ivorExtras: [Extra] = [.accent,
                                   .articulation,
                                   .attackVelocity,
                                   .breathMark,
                                   .downBow,
                                   .dynamicMark,
                                   .dynamicWords,
                                   .exportBeam,
                                   .exportClef,
                                   .exportStaff,
                                   .exportVoice,
                                   .expressionValue,
                                   .fingering,
                                   .harmonic,
                                   .heldSeconds,
                                   .marcato,
                                   .meterSymbol,
                                   .midiChannel,
                                   .midiKeyPressure,
                                   .midiPan,
                                   .midiTimeCode,
                                   .midiTimeSignature,
                                   .midiUnpitched,
                                   .nonArpeggio,
                                   .ornamentNote,
                                   .pizzicato,
                                   .rampDuration,
                                   .rampEndTempo,
                                   .rampStartTempo,
                                   .releaseVelocity,
                                   .slurEnd,
                                   .slurStart,
                                   .staccato,
                                   .tempoText,
                                   .tenuto,
                                   .turn,
                                   .upBow]

        #expect(Extra.definitions.map(\.name) == ivorExtras.map(\.name).sorted())
    }

    @Test
    func definitions_doublesMustBePositive() throws {
        for extra in [Extra.heldSeconds, .rampDuration, .rampEndTempo, .rampStartTempo] {
            let definition = try #require(Extra.definition(named: extra.name))

            #expect(definition.accepts([.double(0.5)]))
            #expect(!definition.accepts([.double(0)]))
            #expect(!definition.accepts([.double(-1)]))
            #expect(!definition.accepts([.int(1)]))
            #expect(!definition.accepts([]))
        }
    }

    @Test
    func definitions_exportBeam() throws {
        let definition = try #require(Extra.definition(named: Extra.exportBeam.name))

        #expect(definition.accepts([.string("single")]))
        #expect(definition.accepts([.string("begin")]))
        #expect(definition.accepts([.string("continue"), .string("forwardHook"), .string("backwardHook")]))
        #expect(definition.accepts(Array(repeating: .string("end"), count: 8)))
        #expect(!definition.accepts([]))
        #expect(!definition.accepts([.string("forwardHook")]))
        #expect(!definition.accepts([.string("begin"), .string("single")]))
        #expect(!definition.accepts(Array(repeating: .string("end"), count: 9)))
    }

    @Test
    func definitions_flagsTakeNoValues() throws {
        let flags: [Extra] = [.accent,
                              .breathMark,
                              .downBow,
                              .harmonic,
                              .marcato,
                              .ornamentNote,
                              .pizzicato,
                              .staccato,
                              .tenuto,
                              .turn,
                              .upBow]

        for flag in flags {
            let definition = try #require(Extra.definition(named: flag.name))

            #expect(definition.targets == [.note])
            #expect(definition.values.isEmpty)
            #expect(definition.accepts([]))
            #expect(!definition.accepts([.int(1)]))
        }
    }

    @Test
    func definitions_forTarget() {
        #expect(Extra.definitions(for: .meterEntry).map(\.name) == [Extra.meterSymbol.name,
                                                                    Extra.midiTimeSignature.name])
        #expect(Extra.definitions(for: .pedalEntry).isEmpty)
        #expect(Extra.definitions(for: .note).contains { $0.name == Extra.accent.name })
    }

    @Test
    func definitions_freeTextTakesAnyString() throws {
        for extra in [Extra.articulation, .dynamicMark, .dynamicWords, .fingering, .tempoText] {
            let definition = try #require(Extra.definition(named: extra.name))

            #expect(definition.accepts([.string("anything at all")]))
            #expect(!definition.accepts([.int(1)]))
            #expect(!definition.accepts([]))
        }
    }

    @Test
    func definitions_integersAreBounded() throws {
        let ranges: [(Extra, ClosedRange<Int>)] = [(.attackVelocity, 0...127),
                                                   (.exportStaff, 1...64),
                                                   (.exportVoice, 1...64),
                                                   (.expressionValue, 0...127),
                                                   (.midiChannel, 1...16),
                                                   (.midiKeyPressure, 0...127),
                                                   (.midiPan, 0...16_383),
                                                   (.midiUnpitched, 1...128),
                                                   (.releaseVelocity, 1...127)]

        for (extra, range) in ranges {
            let definition = try #require(Extra.definition(named: extra.name))

            #expect(definition.accepts([.int(range.lowerBound)]))
            #expect(definition.accepts([.int(range.upperBound)]))
            #expect(!definition.accepts([.int(range.lowerBound - 1)]))
            #expect(!definition.accepts([.int(range.upperBound + 1)]))
            #expect(!definition.accepts([]))
        }
    }

    @Test
    func definitions_slursTakeAnOptionalID() throws {
        for extra in [Extra.slurEnd, .slurStart] {
            let definition = try #require(Extra.definition(named: extra.name))

            #expect(definition.values.map(\.role) == [.slurID])
            #expect(definition.accepts([]))
            #expect(definition.accepts([.string("1")]))
            #expect(!definition.accepts([.int(1)]))
            #expect(!definition.accepts([.string("1"), .string("2")]))
        }
    }

    @Test
    func definitions_stringsAreLimitedToTheirChoices() throws {
        let choices: [(Extra, [String])] = [(.exportClef, ["treble", "bass", "alto", "tenor", "treble8vb", "percussion"]),
                                            (.meterSymbol, ["common", "cut"])]

        for (extra, strings) in choices {
            let definition = try #require(Extra.definition(named: extra.name))

            #expect(strings.allSatisfy { definition.accepts([.string($0)]) })
            #expect(!definition.accepts([.string("unknown")]))
            #expect(!definition.accepts([]))
        }
    }

    @Test
    func definitions_targets() throws {
        let targets: [(Extra, Extra.Target)] = [(.articulation, .note),
                                                (.attackVelocity, .note),
                                                (.dynamicMark, .dynamicEntry),
                                                (.dynamicWords, .dynamicEntry),
                                                (.exportBeam, .note),
                                                (.exportClef, .strand),
                                                (.exportStaff, .strand),
                                                (.exportVoice, .note),
                                                (.expressionValue, .dynamicEntry),
                                                (.fingering, .note),
                                                (.meterSymbol, .meterEntry),
                                                (.midiChannel, .part),
                                                (.midiKeyPressure, .note),
                                                (.midiPan, .panEntry),
                                                (.midiTimeCode, .work),
                                                (.midiTimeSignature, .meterEntry),
                                                (.midiUnpitched, .instrumentEntry),
                                                (.nonArpeggio, .note),
                                                (.rampDuration, .tempoEntry),
                                                (.rampEndTempo, .tempoEntry),
                                                (.rampStartTempo, .tempoEntry),
                                                (.releaseVelocity, .note),
                                                (.slurEnd, .note),
                                                (.slurStart, .note),
                                                (.tempoText, .tempoEntry)]

        for (extra, target) in targets {
            let definition = try #require(Extra.definition(named: extra.name))

            #expect(definition.targets == [target])
        }
    }

    @Test
    func midiTimeCode_takesAFrameRateAndTicks() throws {
        let timeCode = try #require(Extra.definition(named: Extra.midiTimeCode.name))

        #expect(timeCode.accepts([.string("29.97DF"), .int(40)]))
        #expect(!timeCode.accepts([.string("31"), .int(40)]))
        #expect(!timeCode.accepts([.string("29.97DF"), .int(0)]))
        #expect(!timeCode.accepts([.string("29.97DF")]))
    }

    @Test
    func midiTimeSignature_labelsItsValues() throws {
        let timeSignature = try #require(Extra.definition(named: Extra.midiTimeSignature.name))

        #expect(timeSignature.values.map(\.role) == [.clocksPerClick, .thirtySecondsPerQuarter])
        #expect(timeSignature.values.map(\.spec) == [.int(1...255), .int(1...255)])
    }
}
