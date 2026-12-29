// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTuning

extension NoteTable.StoredNote where PitchType == Pitch {

    // MARK: Internal Instance Methods

    //
    // Whether this note can take `spelling`, the new spellings of its pitches: its pitches stay as
    // many as they were, a written partner stays on its side, and no partner is left to a rule,
    // which would work it out from the spelling.
    //
    internal func accepts(spelling: [Pitch: Pitch]) -> Bool {
        if case .step(_, written: nil) = ornamentation?.ornament?.partner {
            return false
        }

        let pitches = Set([startPitch, endPitch] + (ornamentation?.pitches ?? []))
        let newOrnamentation = ornamentation?.mapPitches { spelling[$0] ?? $0 }

        return Set(pitches.map { spelling[$0] ?? $0 }).count == pitches.count
            && !NoteTable.hasPartnerOnWrongSide(newOrnamentation,
                                                startPitch: spelling[startPitch] ?? startPitch)
    }

    //
    // This note with each of its pitches in `spelling` spelled as it says.
    //
    internal func respelled(_ spelling: [Pitch: Pitch]) -> Self {
        Self(noteID: noteID,
             attack: attack,
             duration: duration,
             startPitch: spelling[startPitch] ?? startPitch,
             endPitch: spelling[endPitch] ?? endPitch,
             extras: extras,
             ornamentation: ornamentation?.mapPitches { spelling[$0] ?? $0 })
    }
}
