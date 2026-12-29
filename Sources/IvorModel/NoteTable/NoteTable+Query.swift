// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiTools

extension NoteTable {

    // MARK: Public Instance Properties

    /// The arpeggio groups the notes in this table belong to, whether as a roll or as a bracket
    /// that keeps them from being rolled (see ``Extra/nonArpeggio``).
    ///
    /// Tones of one part, in any of its strands, that share an attack and an ``ArpeggioGroup``
    /// roll as one, so a new roll needs a group no strand of the part uses (see
    /// ``Part/unusedArpeggioGroup``).
    public var arpeggioGroups: Set<ArpeggioGroup> {
        Set(notes.compactMap { $0.ornamentation?.arpeggio?.group } + notes.compactMap { $0.extras?.nonArpeggioGroup })
    }

    // MARK: Public Instance Methods

    /// Returns the identities of the notes whose attack time falls within a range.
    ///
    /// - Parameter range:  The closed range of attack times to select.
    ///
    /// - Returns:  The identities of the matching notes, for use with any transform’s
    ///             `noteIDs:` parameter.
    public func attackingIn(_ range: ClosedRange<TimeType>) -> Set<NoteID> {
        Set(notes.filter { range.contains($0.attack) }.map(\.noteID))
    }

    /// Returns the identities of the notes whose pitch — start, end, or anything a portamento
    /// glides through — falls within a range.
    ///
    /// - Parameter range:  The closed range of pitches to select.
    ///
    /// - Returns:  The identities of the matching notes, for use with any transform’s
    ///             `noteIDs:` parameter.
    public func pitchIn(_ range: ClosedRange<PitchType>) -> Set<NoteID> {
        Set(notes.filter { $0.minimumPitch <= range.upperBound && $0.maximumPitch >= range.lowerBound }.map(\.noteID))
    }

    /// Returns the identities of the notes sounding at any point within a range — that is, whose
    /// attack-to-release span overlaps the range, not only notes that attack within it.
    ///
    /// - Parameter range:  The closed range of times to select.
    ///
    /// - Returns:  The identities of the matching notes, for use with any transform’s
    ///             `noteIDs:` parameter.
    public func soundingIn(_ range: ClosedRange<TimeType>) -> Set<NoteID> {
        Set(notes.filter { $0.attack <= range.upperBound && $0.release >= range.lowerBound }.map(\.noteID))
    }

    // MARK: Internal Instance Methods

    //
    // This table with the given notes an octave higher. A note too high for that, or with
    // ornamentation, whose pitches would have to follow, is left as it was.
    //
    internal func raisingByOctave(_ noteIDs: Set<NoteID>) -> Self where PitchType: TemplatePitch {
        let raised = notes.map { note in
            guard noteIDs.contains(note.noteID),
                  note.ornamentation == nil,
                  let startPitch = note.startPitch.shifted(octaves: 1),
                  let endPitch = note.endPitch.shifted(octaves: 1)
            else { return note }

            return StoredNote(noteID: note.noteID,
                              attack: note.attack,
                              duration: note.duration,
                              startPitch: startPitch,
                              endPitch: endPitch,
                              extras: note.extras,
                              ornamentation: nil)
        }

        return Self(notes: raised.sorted())
    }

    //
    // This table with each roll's and non-arpeggio bracket's group replaced as `groups` maps it; a
    // group it doesn't map is kept. Used to keep the rolls and brackets of notes brought together
    // from different parts apart.
    //
    internal func regroupingArpeggios(_ groups: [ArpeggioGroup: ArpeggioGroup]) -> Self {
        Self(notes: notes.map { note in
            let arpeggio = note.ornamentation?.arpeggio
            let rollGroup = arpeggio.flatMap { groups[$0.group] }
            let bracketGroup = note.extras?.nonArpeggioGroup.flatMap { groups[$0] }

            guard rollGroup != nil || bracketGroup != nil
            else { return note }

            var extras = note.extras
            var ornamentation = note.ornamentation

            if let bracketGroup {
                extras = extras?.settingNonArpeggioGroup(bracketGroup)
            }

            if let arpeggio, let rollGroup {
                ornamentation = Ornamentation(graceBefore: ornamentation?.graceBefore,
                                              graceAfter: ornamentation?.graceAfter,
                                              ornament: ornamentation?.ornament,
                                              arpeggio: Arpeggio(group: rollGroup,
                                                                 direction: arpeggio.direction,
                                                                 execution: arpeggio.execution),
                                              fermata: ornamentation?.fermata)
            }

            return StoredNote(noteID: note.noteID,
                              attack: note.attack,
                              duration: note.duration,
                              startPitch: note.startPitch,
                              endPitch: note.endPitch,
                              extras: extras,
                              ornamentation: ornamentation)
        })
    }

    //
    // This table with each note that `releases` names released then instead, unless that's before
    // its attack, and with the extra `extra` makes of the note as it was. Changing them one at a time with `moveDuration(noteID:to:)` would go over the
    // whole table for each.
    //
    internal func releasing(at releases: [NoteID: TimeType],
                            markedWith extra: (StoredNote) -> Extra) -> Self {
        let released = notes.map { note in
            guard let release = releases[note.noteID],
                  let span = note.attack.duration(to: release),
                  span.direction == .forward
            else { return note }

            return StoredNote(noteID: note.noteID,
                              attack: note.attack,
                              duration: span.duration,
                              startPitch: note.startPitch,
                              endPitch: note.endPitch,
                              extras: (note.extras ?? Extras()).inserting(extra(note)),
                              ornamentation: note.ornamentation)
        }

        return Self(notes: released.sorted())
    }
}
