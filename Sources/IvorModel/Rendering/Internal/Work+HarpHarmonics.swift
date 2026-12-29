// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiTools

extension Work {

    // MARK: Internal Instance Methods

    //
    // Raises a work's harp notes marked as harmonics to the octave above, where they sound (see
    // `RenderingOptions.soundsHarpHarmonics`): in any pitch notation, as a work converted from
    // standard pitch keeps its harps and its marks. In keyboard pitch, an octave is twelve keys.
    //
    internal mutating func soundHarpHarmonics() throws(Error) {
        switch content.cases {
        case let .absoluteScore(parts, _, _, _):
            try _soundHarpHarmonics(parts)

        case let .absoluteWall(parts, _):
            try _soundHarpHarmonics(parts)

        case let .keyboardScore(parts, _, _, _):
            try _soundHarpHarmonics(parts)

        case let .keyboardWall(parts, _):
            try _soundHarpHarmonics(parts)

        case let .standardScore(parts, _, _, _):
            try _soundHarpHarmonics(parts)

        case let .standardWall(parts, _):
            try _soundHarpHarmonics(parts)
        }
    }

    // MARK: Private Instance Methods

    private mutating func _soundHarpHarmonics<TimeType: TimeProtocol,
                                              PitchType: TemplatePitch>(_ parts: [Part<TimeType, PitchType>]) throws(Error) {
        for part in parts {
            guard let isHarpNote = harpNoteTest(for: part)
            else { continue }

            let noteIDs = Set(part.strands.flatMap { strand in
                strand.noteTable
                    .filter { $0.extras?.isHarmonic == true && isHarpNote(strand, $0.attack) }
                    .map(\.noteID)
            })

            guard !noteIDs.isEmpty
            else { continue }

            _ = try modifyPart(part.partID, as: Part<TimeType, PitchType>.self) { part in
                for index in part.strands.indices {
                    part.strands[index].noteTable = part.strands[index].noteTable.raisingByOctave(noteIDs)
                }
            }
        }
    }
}
