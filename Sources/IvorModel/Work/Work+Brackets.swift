// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Puts chords under brackets that keep them from being rolled (see ``Extra/nonArpeggio``).
    ///
    /// The given notes of one part that share an attack, in any of its strands, are one chord and
    /// get one bracket, in place of any they were under. Notes that make no chord of at least two
    /// pitches are left alone, and so is a chord with a rolled note, which can’t be both.
    ///
    /// - Parameter noteIDs:    The IDs of the notes to bracket, wherever they are in this work.
    ///
    /// - Returns:  The number of chords bracketed.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` if an ID isn’t in this work.
    @discardableResult
    public mutating func bracketChords(_ noteIDs: Set<NoteID>) throws(Error) -> Int {
        try editingContent { content throws(Error) in
            try Self._bracketChords(noteIDs, in: &content.body)
        }
    }

    /// Removes the brackets that keep chords from being rolled (see ``Extra/nonArpeggio``) from
    /// the chords the given notes are in. A bracket goes from every note under it, not only the
    /// given ones.
    ///
    /// - Parameter noteIDs:    The IDs of the notes whose brackets to remove, wherever they are in
    ///                         this work.
    ///
    /// - Returns:  The number of brackets removed.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownNoteID(_:)`` if an ID isn’t in this work.
    @discardableResult
    public mutating func removeBrackets(from noteIDs: Set<NoteID>) throws(Error) -> Int {
        try editingContent { content throws(Error) in
            try Self._removeBrackets(from: noteIDs, in: &content.body)
        }
    }

    // MARK: Private Type Methods

    private static func _bracketChords(_ noteIDs: Set<NoteID>,
                                       in body: inout some Body) throws(Error) -> Int {
        let partIndices = try Set(noteLocations(of: noteIDs, in: body).values.map(\.part))
        var count = 0

        for index in partIndices.sorted() {
            let notes = body.parts[index].strands.flatMap(\.noteTable).filter { noteIDs.contains($0.noteID) }
            let chords = Dictionary(grouping: notes, by: \.attack).sorted { $0.key < $1.key }.map(\.value).filter { chord in
                Set(chord.map(\.startPitch)).count > 1 && chord.allSatisfy { $0.ornamentation?.arpeggio == nil }
            }

            let firstGroup = body.parts[index].unusedArpeggioGroup.uintValue
            var groups: [NoteID: ArpeggioGroup] = [:]

            for (offset, chord) in chords.enumerated() {
                for note in chord {
                    groups[note.noteID] = ArpeggioGroup(uintValue: firstGroup + UInt(offset))
                }
            }

            _setBrackets(groups.mapValues(Optional.some), in: &body.parts[index].strands)
            count += chords.count
        }

        return count
    }

    private static func _removeBrackets(from noteIDs: Set<NoteID>,
                                        in body: inout some Body) throws(Error) -> Int {
        let partIndices = try Set(noteLocations(of: noteIDs, in: body).values.map(\.part))
        var count = 0

        for index in partIndices.sorted() {
            let bracketed = body.parts[index].strands.flatMap(\.noteTable).filter { $0.extras?.nonArpeggioGroup != nil }
            let brackets = Dictionary(grouping: bracketed, by: \.attack).values.flatMap { notes in
                Dictionary(grouping: notes) { $0.extras?.nonArpeggioGroup }.values
            }
            let removed = brackets.filter { $0.contains { noteIDs.contains($0.noteID) } }

            _setBrackets(Dictionary(uniqueKeysWithValues: removed.flatMap(\.self).map { ($0.noteID, nil) }),
                         in: &body.parts[index].strands)
            count += removed.count
        }

        return count
    }

    //
    // Puts each note that `groups` names under the bracket with its number, or under none.
    //
    private static func _setBrackets(_ groups: [NoteID: ArpeggioGroup?],
                                     in strands: inout [Strand<some TimeProtocol, some PitchProtocol>]) {
        for index in strands.indices {
            for note in strands[index].noteTable {
                guard let group = groups[note.noteID]
                else { continue }

                let extras = (note.extras ?? Extras()).settingNonArpeggioGroup(group)

                strands[index].noteTable.updateExtras(noteID: note.noteID,
                                                      extras: extras.isEmpty ? nil : extras)
            }
        }
    }
}
