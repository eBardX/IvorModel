// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiTools

internal import IvorSMPTE

// The definition of every extra declared in `Extra+Ivor.swift`, as data: what each is attached
// to, and what its payload holds. An extra added there gets its definition here.
extension Extra {

    // MARK: Public Type Properties

    /// The definitions of every extra Ivor attaches to the model, sorted by name.
    public static let definitions: [Definition] = (flagDefinitions + valueDefinitions).sorted { $0.name < $1.name }

    // MARK: Public Type Methods

    /// Returns the definition of the known extra with the given name.
    ///
    /// - Parameter name:   The name to look up. It must match exactly, including case.
    ///
    /// - Returns:  The definition, or `nil` if no known extra has that name.
    public static func definition(named name: Name) -> Definition? {
        definitions.first { $0.name == name }
    }

    /// Returns the definitions of the known extras attached to the given kind of model value.
    ///
    /// - Parameter target: The kind of model value.
    ///
    /// - Returns:  The definitions, sorted by name.
    public static func definitions(for target: Target) -> [Definition] {
        definitions.filter { $0.targets.contains(target) }
    }

    // MARK: Private Type Properties

    private static let beam = ValueSpec.string(["begin", "continue", "end", "forwardHook", "backwardHook"])

    private static let clefs = ValueSpec.string(["treble", "bass", "alto", "tenor", "treble8vb", "percussion"])

    private static let firstBeam = ValueSpec.string(["begin", "continue", "end", "single"])

    //
    // The bare flags, all on notes.
    //
    private static let flagDefinitions: [Definition] = [accent,
                                                        breathMark,
                                                        downBow,
                                                        harmonic,
                                                        marcato,
                                                        ornamentNote,
                                                        pizzicato,
                                                        staccato,
                                                        tenuto,
                                                        turn,
                                                        upBow].map {
        Definition(name: $0.name,
                   targets: [.note])
    }

    private static let frameRates = ValueSpec.string(SMPTEFrameRate.allCases.map(\.description))

    private static let midiByte = ValueSpec.int(0...127)

    private static let text = ValueSpec.string(nil)

    private static let ticks = ValueSpec.int(1...255)

    //
    // Every extra with a payload.
    //
    private static let valueDefinitions: [Definition] = [Definition(name: articulation.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.text, text)]),
                                                         Definition(name: attackVelocity.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.velocity, midiByte)]),
                                                         Definition(name: dynamicMark.name,
                                                                    targets: [.dynamicEntry],
                                                                    values: [ValueSlot(.mark, text)]),
                                                         Definition(name: dynamicWords.name,
                                                                    targets: [.dynamicEntry],
                                                                    values: [ValueSlot(.text, text)]),
                                                         Definition(name: exportBeam.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.beam, firstBeam)]
                                                                        + Array(repeating: ValueSlot(.beam, beam), count: 7),
                                                                    minimumValueCount: 1),
                                                         Definition(name: exportClef.name,
                                                                    targets: [.strand],
                                                                    values: [ValueSlot(.clef, clefs)]),
                                                         Definition(name: exportStaff.name,
                                                                    targets: [.strand],
                                                                    values: [ValueSlot(.staff, .int(1...64))]),
                                                         Definition(name: exportVoice.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.voice, .int(1...64))]),
                                                         Definition(name: expressionValue.name,
                                                                    targets: [.dynamicEntry],
                                                                    values: [ValueSlot(.expression, midiByte)]),
                                                         Definition(name: fingering.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.fingering, text)]),
                                                         Definition(name: heldSeconds.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.seconds, .positiveDouble)]),
                                                         Definition(name: meterSymbol.name,
                                                                    targets: [.meterEntry],
                                                                    values: [ValueSlot(.symbol, .string(["common", "cut"]))]),
                                                         Definition(name: midiChannel.name,
                                                                    targets: [.part],
                                                                    values: [ValueSlot(.channel, .int(1...16))]),
                                                         Definition(name: midiKeyPressure.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.pressure, midiByte)]),
                                                         Definition(name: midiPan.name,
                                                                    targets: [.panEntry],
                                                                    values: [ValueSlot(.pan, .int(0...16_383))]),
                                                         Definition(name: midiTimeCode.name,
                                                                    targets: [.work],
                                                                    values: [ValueSlot(.frameRate, frameRates),
                                                                             ValueSlot(.ticksPerFrame, ticks)]),
                                                         Definition(name: midiTimeSignature.name,
                                                                    targets: [.meterEntry],
                                                                    values: [ValueSlot(.clocksPerClick, ticks),
                                                                             ValueSlot(.thirtySecondsPerQuarter, ticks)]),
                                                         Definition(name: midiUnpitched.name,
                                                                    targets: [.instrumentEntry],
                                                                    values: [ValueSlot(.noteNumber, .int(1...128))]),
                                                         Definition(name: nonArpeggio.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.bracket, .int(1...Int(Int32.max)))]),
                                                         Definition(name: rampDuration.name,
                                                                    targets: [.tempoEntry],
                                                                    values: [ValueSlot(.duration, .positiveDouble)]),
                                                         Definition(name: rampEndTempo.name,
                                                                    targets: [.tempoEntry],
                                                                    values: [ValueSlot(.endTempo, .positiveDouble)]),
                                                         Definition(name: rampStartTempo.name,
                                                                    targets: [.tempoEntry],
                                                                    values: [ValueSlot(.startTempo, .positiveDouble)]),
                                                         Definition(name: releaseVelocity.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.velocity, .int(1...127))]),
                                                         Definition(name: slurEnd.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.slurID, text)],
                                                                    minimumValueCount: 0),
                                                         Definition(name: slurStart.name,
                                                                    targets: [.note],
                                                                    values: [ValueSlot(.slurID, text)],
                                                                    minimumValueCount: 0),
                                                         Definition(name: tempoText.name,
                                                                    targets: [.tempoEntry],
                                                                    values: [ValueSlot(.text, text)])]
}
