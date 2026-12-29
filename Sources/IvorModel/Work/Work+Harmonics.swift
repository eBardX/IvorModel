// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Returns the notes of a part that a pedal harp plays: in a part that plays one, those it
    /// plays, leaving out other instruments’; in a part that plays none but has harp pedal entries
    /// or muffles, all of them. Only a work in standard pitch has any.
    ///
    /// - Parameter partID: The ID of the part.
    ///
    /// - Returns:  The IDs of the notes; empty if there are none, or no part has `partID`.
    public func harpNoteIDs(partID: PartID) -> Set<NoteID> {
        func noteIDs(in body: some Body) -> Set<NoteID> {
            harpNoteIDs(in: body.parts.filter { $0.partID == partID })
        }

        return noteIDs(in: content.body)
    }

    /// Marks notes as harmonics (see ``Extra/harmonic``), whatever plays them.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to mark, wherever they are in this work.
    ///
    /// - Returns:  The number of notes marked that weren’t before.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` if an ID isn’t in this work.
    @discardableResult
    public mutating func markHarmonics(_ noteIDs: Set<NoteID>) throws(Error) -> Int {
        try editingContent { content throws(Error) in
            try Self._setHarmonics(noteIDs, to: true, in: &content.body)
        }
    }

    /// Removes the mark of a harmonic (see ``Extra/harmonic``) from notes.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to unmark, wherever they are in this work.
    ///
    /// - Returns:  The number of notes that were marked.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` if an ID isn’t in this work.
    @discardableResult
    public mutating func unmarkHarmonics(_ noteIDs: Set<NoteID>) throws(Error) -> Int {
        try editingContent { content throws(Error) in
            try Self._setHarmonics(noteIDs, to: false, in: &content.body)
        }
    }

    // MARK: Private Type Methods

    private static func _setHarmonics(_ noteIDs: Set<NoteID>,
                                      to isHarmonic: Bool,
                                      in body: inout some Body) throws(Error) -> Int {
        let partIndices = try Set(noteLocations(of: noteIDs, in: body).values.map(\.part))
        var count = 0

        for part in partIndices {
            for strand in body.parts[part].strands.indices {
                for note in body.parts[part].strands[strand].noteTable where noteIDs.contains(note.noteID) {
                    guard (note.extras?.isHarmonic ?? false) != isHarmonic
                    else { continue }

                    let others = (note.extras?.elements ?? []).filter { $0.name != Extra.harmonic.name }
                    let extras = Extras(elements: isHarmonic ? others + [.harmonic] : others)

                    body.parts[part].strands[strand].noteTable.updateExtras(noteID: note.noteID,
                                                                            extras: extras.isEmpty ? nil : extras)
                    count += 1
                }
            }
        }

        return count
    }
}
