// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Internal Instance Methods

    //
    // The notes of `parts` that a harp plays, which only standard pitch can say.
    //
    internal func harpNoteIDs<PitchType: PitchProtocol>(in parts: [Part<some TimeProtocol, PitchType>]) -> Set<NoteID> {
        guard PitchType.self == Pitch.self
        else { return [] }

        var noteIDs: Set<NoteID> = []

        for part in parts {
            guard let isHarpNote = harpNoteTest(for: part)
            else { continue }

            for strand in part.strands {
                for note in strand.noteTable where isHarpNote(strand, note.attack) {
                    noteIDs.insert(note.noteID)
                }
            }
        }

        return noteIDs
    }

    //
    // A test of whether a strand's note attacking at a time is played on a harp, or `nil` if none
    // of `part`'s are. In a part that plays a pedal harp, those are the notes whose own strand is
    // playing one at their attack, so a violin strand beside a harp strand is left out; in a part
    // that plays none but has harp pedal entries or muffles, all of them.
    //
    internal func harpNoteTest<TimeType: TimeProtocol,
                               PitchType: PitchProtocol>(for part: Part<TimeType, PitchType>) -> ((Strand<TimeType, PitchType>, TimeType) -> Bool)? {
        guard playsPedalHarp(part.partID)
        else { return part.harpPedals.isEmpty && part.harpMuffles.isEmpty ? nil : { _, _ in true } }

        return { strand, attack in
            instruments[instrumentID(in: part,
                                     strand: strand,
                                     at: attack)]?.profile.isPedalHarp == true
        }
    }
}
