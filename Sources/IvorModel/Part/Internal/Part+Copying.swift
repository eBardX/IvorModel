// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

//
// What `Work` asks of a part when it copies some of its notes into new parts or strands.
//
extension Part {

    // MARK: Internal Instance Methods

    //
    // This part with each instrument table, its strands' own included, changed by `transform`.
    //
    internal func changingInstrumentTables(_ transform: (InstrumentTable<TimeType>) -> InstrumentTable<TimeType>) -> Self {
        var part = self

        part.instrumentTable = transform(instrumentTable)

        for index in part.strands.indices {
            part.strands[index].instrumentTable = strands[index].instrumentTable.map(transform)
        }

        return part
    }

    //
    // This part as a new one: a fresh identity for it, its strands and its notes, with the new ID
    // of each note by its old one.
    //
    internal func renewingIDs() -> (part: Self, noteIDs: [NoteID: NoteID]) {
        let part = duplicated()

        return (part, Dictionary(uniqueKeysWithValues: zip(noteIDs, part.noteIDs)))
    }

    //
    // This part with only the notes `noteIDs` names, the strands that hold them, and what its
    // tables have in force while they sound (see `trimmingTables(to:)`), or `nil` if it has none
    // of them. A slur with only one end taken is dropped.
    //
    internal func takingNotes(_ noteIDs: Set<NoteID>) -> Self? {
        var part = self

        part.strands = strands.compactMap { strand in
            var strand = strand

            strand.noteTable = strand.noteTable.partitionedSplittingSlurs(by: noteIDs).taken

            return strand.noteTable.isEmpty ? nil : strand
        }

        return part.timeRange.map(part.trimmingTables(to:))
    }
}
